<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    private function userData(object $user): array
    {
        return [
            'user_id' => $user->user_id,
            'name' => $user->full_name,
            'email' => $user->email,
            'photo' => $user->photo ?? null,
        ];
    }

    private function createSession(
        object $user,
        string $message,
        int $status = 200
    ): JsonResponse {
        $plainToken = Str::random(80);

        DB::table('api_tokens')->insert([
            'user_id' => $user->user_id,
            'token_hash' => hash('sha256', $plainToken),
            'expires_at' => now()->addDays(30),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => $message,
            'token' => $plainToken,
            'user' => $this->userData($user),
        ], $status);
    }

    public function signup(Request $request): JsonResponse
    {
        $name = trim((string) $request->input('name', ''));
        $email = strtolower(trim((string) $request->input('email', '')));
        $password = (string) $request->input('password', '');

        if ($name === '') {
            $name = 'User';
        }

        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid email address.',
            ], 422);
        }

        if (strlen($password) < 6) {
            return response()->json([
                'success' => false,
                'message' => 'Password must be at least 6 characters.',
            ], 422);
        }

        if (DB::table('users')->where('email', $email)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'This email is already registered.',
            ], 409);
        }

        DB::table('users')->insert([
            'full_name' => $name,
            'email' => $email,
            'password_hash' => Hash::make($password),
            'is_active' => 1,
            'email_verified' => 0,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $user = DB::table('users')
            ->where('email', $email)
            ->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Could not create account.',
            ], 500);
        }

        return $this->createSession(
            $user,
            'Account created successfully.',
            201
        );
    }

    public function login(Request $request): JsonResponse
    {
        $email = strtolower(trim((string) $request->input('email', '')));
        $password = (string) $request->input('password', '');

        $user = DB::table('users')
            ->where('email', $email)
            ->where('is_active', 1)
            ->first();

        if (!$user || !Hash::check($password, $user->password_hash)) {
            return response()->json([
                'success' => false,
                'message' => 'Wrong email or password.',
            ], 401);
        }

        return $this->createSession(
            $user,
            'Login successful.'
        );
    }

    private function authenticatedUser(Request $request): ?object
    {
        $plainToken = $request->bearerToken();

        if (!$plainToken) {
            return null;
        }

        $token = DB::table('api_tokens')
            ->where('token_hash', hash('sha256', $plainToken))
            ->first();

        if (!$token) {
            return null;
        }

        if (
            $token->expires_at &&
            now()->greaterThan($token->expires_at)
        ) {
            DB::table('api_tokens')
                ->where('token_id', $token->token_id)
                ->delete();

            return null;
        }

        return DB::table('users')
            ->where('user_id', $token->user_id)
            ->where('is_active', 1)
            ->first();
    }

    private function unauthenticated(): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => 'Unauthenticated.',
        ], 401);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $this->authenticatedUser($request);

        if (!$user) {
            return $this->unauthenticated();
        }

        return response()->json([
            'success' => true,
            'user' => $this->userData($user),
        ]);
    }

    /**
     * Used by both Edit Profile (name + email) and the profile photo upload
     * (photo only). Only the fields that are sent get updated.
     */
    public function updateProfile(Request $request): JsonResponse
    {
        $user = $this->authenticatedUser($request);

        if (!$user) {
            return $this->unauthenticated();
        }

        $updates = [];

        if ($request->has('name')) {
            $name = trim((string) $request->input('name', ''));

            if ($name === '') {
                return response()->json([
                    'success' => false,
                    'message' => 'Name is required.',
                ], 422);
            }

            $updates['full_name'] = $name;
        }

        if ($request->has('email')) {
            $email = strtolower(trim((string) $request->input('email', '')));

            if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Invalid email address.',
                ], 422);
            }

            $taken = DB::table('users')
                ->where('email', $email)
                ->where('user_id', '!=', $user->user_id)
                ->exists();

            if ($taken) {
                return response()->json([
                    'success' => false,
                    'message' => 'This email is already registered.',
                ], 409);
            }

            $updates['email'] = $email;
        }

        // Photo is stored only if the users table has a "photo" column.
        if (
            $request->has('photo') &&
            Schema::hasColumn('users', 'photo')
        ) {
            $photo = $request->input('photo');
            $updates['photo'] = ($photo === null || $photo === '')
                ? null
                : (string) $photo;
        }

        if (!empty($updates)) {
            $updates['updated_at'] = now();

            DB::table('users')
                ->where('user_id', $user->user_id)
                ->update($updates);
        }

        $fresh = DB::table('users')
            ->where('user_id', $user->user_id)
            ->first();

        return response()->json([
            'success' => true,
            'message' => 'Profile updated successfully.',
            'user' => $this->userData($fresh),
        ]);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $user = $this->authenticatedUser($request);

        if (!$user) {
            return $this->unauthenticated();
        }

        $old = (string) $request->input('old_password', '');
        $new = (string) $request->input('new_password', '');

        if ($old === '' || $new === '') {
            return response()->json([
                'success' => false,
                'message' => 'Current and new password are required.',
            ], 422);
        }

        if (strlen($new) < 6) {
            return response()->json([
                'success' => false,
                'message' => 'Password must be at least 6 characters.',
            ], 422);
        }

        if (!Hash::check($old, $user->password_hash)) {
            return response()->json([
                'success' => false,
                'message' => 'Current password is incorrect.',
            ], 422);
        }

        DB::table('users')
            ->where('user_id', $user->user_id)
            ->update([
                'password_hash' => Hash::make($new),
                'updated_at' => now(),
            ]);

        // Sign out other devices, keep this one logged in.
        $currentHash = hash('sha256', (string) $request->bearerToken());

        DB::table('api_tokens')
            ->where('user_id', $user->user_id)
            ->where('token_hash', '!=', $currentHash)
            ->delete();

        return response()->json([
            'success' => true,
            'message' => 'Password changed successfully.',
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $plainToken = $request->bearerToken();

        if ($plainToken) {
            DB::table('api_tokens')
                ->where('token_hash', hash('sha256', $plainToken))
                ->delete();
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout successful.',
        ]);
    }
}