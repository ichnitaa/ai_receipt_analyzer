<?php

namespace App\Support;

use DateTime;
use InvalidArgumentException;

final class ReceiptHelpers
{
    /** Trim and cut text; returns null when empty. */
    public static function txt($value, int $max): ?string
    {
        if ($value === null || !is_scalar($value)) {
            return null;
        }
        $value = trim((string) $value);
        return $value === '' ? null : mb_substr($value, 0, $max);
    }

    /**
     * Lenient money used by the analyzer (never negative).
     * Understands "$12.50", "12,50", "1.234,56", Khmer digits, "(3.00)".
     * Self-contained: does not need any other class.
     */
    public static function cleanMoney($value): float
    {
        if ($value === null || $value === '') {
            return 0.0;
        }

        if (is_int($value) || is_float($value)) {
            return max(0.0, round((float) $value, 2));
        }

        if (!is_scalar($value)) {
            return 0.0;
        }

        $s = strtr((string) $value, [
            '០' => '0', '១' => '1', '២' => '2', '៣' => '3', '៤' => '4',
            '៥' => '5', '៦' => '6', '៧' => '7', '៨' => '8', '៩' => '9',
        ]);

        $s = preg_replace('/[^0-9.,]/', '', $s);

        if ($s === null || $s === '') {
            return 0.0;
        }

        $lastDot = strrpos($s, '.');
        $lastComma = strrpos($s, ',');

        if ($lastDot !== false && $lastComma !== false) {
            // The separator that appears last is the decimal one.
            if ($lastComma > $lastDot) {
                $s = str_replace('.', '', $s);
                $s = str_replace(',', '.', $s);
            } else {
                $s = str_replace(',', '', $s);
            }
        } elseif ($lastComma !== false) {
            // "12,50" -> decimal comma; "1,234" -> thousands separator.
            $decimals = strlen($s) - $lastComma - 1;
            $s = $decimals === 3 ? str_replace(',', '', $s) : str_replace(',', '.', $s);
        }

        return max(0.0, round((float) $s, 2));
    }

    /** Strict money used when saving (throws on bad input). */
    public static function strictMoney($value): float
    {
        if (!is_numeric($value)) {
            throw new InvalidArgumentException('Invalid monetary value.');
        }
        $number = (float) $value;
        if (!is_finite($number) || $number < 0) {
            throw new InvalidArgumentException('Amount cannot be negative.');
        }
        return round($number, 2);
    }

    /**
     * Returns Y-m-d or null. Accepts 2024-04-24 and also formats like
     * 24/04/2024 or Apr 24, 2024.
     */
    public static function validDate($value): ?string
    {
        $date = self::txt($value, 30);
        if ($date === null) {
            return null;
        }

        $parsed = DateTime::createFromFormat('!Y-m-d', $date);
        if ($parsed && $parsed->format('Y-m-d') === $date) {
            return $date;
        }

        $time = strtotime(str_replace('/', '-', $date));

        return $time ? date('Y-m-d', $time) : null;
    }

    public static function userId(): int
    {
        return max(1, (int) env('APP_USER_ID', 1));
       

    }
}