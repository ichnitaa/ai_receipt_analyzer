
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
final ValueNotifier<String> lang =
    ValueNotifier<String>('en');


Future<void> loadLang() async {
  final prefs = await SharedPreferences.getInstance();

  final savedLanguage = prefs.getString('lang') ?? 'en';

  lang.value =
      (savedLanguage == 'en' || savedLanguage == 'km')
          ? savedLanguage
          : 'en';
}

Future<void> setLang(String language) async {
  if (language != 'en' && language != 'km') return;

  final prefs = await SharedPreferences.getInstance();

  await prefs.setString('lang', language);

  lang.value = language;
}
String t(String key) {
  if (lang.value == 'km') {
    return _km[key] ?? key;
  }

  return key;
}
const Map<String, String> _km = {


  'Home': 'ទំព័រដើម',
  'Scan': 'ស្កេន',
  'History': 'ប្រវត្តិ',
  'Analytics': 'ស្ថិតិ',
  'Settings': 'ការកំណត់',
  'Language': 'ភាសា',
  'English': 'អង់គ្លេស',
  'Khmer': 'ខ្មែរ',
  'Profile': 'ប្រវត្តិរូប',
  'Save': 'រក្សាទុក',
  'Cancel': 'បោះបង់',
  'Update': 'ធ្វើបច្ចុប្បន្នភាព',
  'Delete': 'លុប',
  'Retry': 'ព្យាយាមម្ដងទៀត',
  'Refresh': 'ធ្វើបច្ចុប្បន្នភាព',
  'Back to Home': 'ត្រឡប់ទៅទំព័រដើម',
  'OK': 'យល់ព្រម',
  'All': 'ទាំងអស់',
  'Total': 'សរុប',
  'Items': 'មុខទំនិញ',
  'Item': 'ទំនិញ',
  'Date': 'កាលបរិច្ឆេទ',
  'Notes': 'កំណត់ចំណាំ',

  'Total Spending': 'ចំណាយសរុប',
  'This Month': 'ខែនេះ',
  'Receipts': 'វិក្កយបត្រ',
  'Recent Receipts': 'វិក្កយបត្រថ្មីៗ',
  'Quick Actions': 'សកម្មភាពរហ័ស',
  'View All': 'មើលទាំងអស់',
  'Upload Image': 'បញ្ចូលរូបភាព',
  'No receipts yet': 'មិនទាន់មានវិក្កយបត្រទេ',
  'Good Morning': 'អរុណសួស្ដី',
  'Good Afternoon': 'សួស្ដីពេលរសៀល',
  'Good Evening': 'សួស្ដីពេលល្ងាច',
  'No new notifications': 'មិនមានការជូនដំណឹងថ្មីទេ',

  'Customize your app experience':
      'ប្ដូរបទពិសោធន៍ប្រើប្រាស់កម្មវិធី',
  'Account': 'គណនី',
  'Profile and account settings':
      'ការកំណត់ប្រវត្តិរូប និងគណនី',
  'Data & Sync': 'ទិន្នន័យ និងការធ្វើសមកាលកម្ម',
  'Backup and restore data': 'បម្រុងទុក និងស្ដារទិន្នន័យ',
  'Backup and restore are not connected yet.':
      'មុខងារបម្រុងទុក និងស្ដារទិន្នន័យមិនទាន់ដំណើរការទេ។',
  'Export Data': 'នាំចេញទិន្នន័យ',
  'Export to PDF or Excel': 'នាំចេញជា PDF ឬ Excel',
  'PDF and Excel export are not connected yet.':
      'មុខងារនាំចេញជា PDF និង Excel មិនទាន់ដំណើរការទេ។',
  'Appearance': 'រូបរាង',
  'Light / Dark mode': 'របៀបភ្លឺ / ងងឹត',
  'About': 'អំពីកម្មវិធី',
  'App version and information': 'កំណែ និងព័ត៌មានកម្មវិធី',
  'Need Help?': 'ត្រូវការជំនួយមែនទេ?',
  'Check our FAQ or contact support for assistance.':
      'សូមមើលសំណួរដែលសួរញឹកញាប់ ឬទាក់ទងផ្នែកជំនួយ។',
  'Contact': 'ទាក់ទង',
  'Contact Support': 'ទាក់ទងផ្នែកជំនួយ',
  'Connect your support email or contact form here.':
      'ភ្ជាប់អ៊ីមែល ឬទម្រង់ទំនាក់ទំនងផ្នែកជំនួយនៅទីនេះ។',
  'AI Receipt & Invoice Analyzer':
      'កម្មវិធីវិភាគវិក្កយបត្រដោយ AI',
  'Scan receipts, extract information, and track expenses.':
      'ស្កេនវិក្កយបត្រ ស្រង់ព័ត៌មាន និងតាមដានការចំណាយ។',

  'Manage your personal information':
      'គ្រប់គ្រងព័ត៌មានផ្ទាល់ខ្លួន',
  'User': 'អ្នកប្រើប្រាស់',
  'Free Plan': 'គម្រោងឥតគិតថ្លៃ',
  'Total Receipts': 'ចំនួនវិក្កយបត្រសរុប',
  'Refresh statistics': 'ធ្វើបច្ចុប្បន្នភាពស្ថិតិ',
  'Edit Profile': 'កែសម្រួលប្រវត្តិរូប',
  'Update your name and email': 'កែប្រែឈ្មោះ និងអ៊ីមែលរបស់អ្នក',
  'Change Password': 'ប្ដូរពាក្យសម្ងាត់',
  'Update your account password':
      'កែប្រែពាក្យសម្ងាត់គណនីរបស់អ្នក',
  'Log Out': 'ចាកចេញ',
  'Logout': 'ចាកចេញ',
  'Sign out from your account': 'ចាកចេញពីគណនីរបស់អ្នក',
  'Change profile photo': 'ប្ដូររូបថតប្រវត្តិរូប',
  'Track your expenses': 'តាមដានការចំណាយរបស់អ្នក',
  'Better habits, brighter future ✨':
      'ទម្លាប់ល្អ អនាគតកាន់តែប្រសើរ ✨',


  'Full name': 'ឈ្មោះពេញ',
  'Email': 'អ៊ីមែល',
  'Enter your name': 'សូមបញ្ចូលឈ្មោះរបស់អ្នក',
  'Enter a valid email': 'សូមបញ្ចូលអ៊ីមែលដែលត្រឹមត្រូវ',



  'Current password': 'ពាក្យសម្ងាត់បច្ចុប្បន្ន',
  'New password': 'ពាក្យសម្ងាត់ថ្មី',
  'Confirm new password': 'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
  'Enter current password': 'សូមបញ្ចូលពាក្យសម្ងាត់បច្ចុប្បន្ន',
  'Use at least 6 characters': 'សូមប្រើយ៉ាងហោចណាស់ ៦ តួអក្សរ',
  'Passwords do not match': 'ពាក្យសម្ងាត់មិនត្រូវគ្នាទេ',
  'Are you sure you want to log out?':
      'តើអ្នកប្រាកដថាចង់ចាកចេញមែនទេ?',



  'Could not load profile.':
      'មិនអាចទាញយកប្រវត្តិរូបបានទេ។',
  'Could not load receipt statistics.':
      'មិនអាចទាញយកស្ថិតិវិក្កយបត្របានទេ។',
  'Profile photo updated.':
      'បានធ្វើបច្ចុប្បន្នភាពរូបថតប្រវត្តិរូប។',
  'Could not select profile photo.':
      'មិនអាចជ្រើសរើសរូបថតប្រវត្តិរូបបានទេ។',
  'Profile updated successfully.':
      'បានធ្វើបច្ចុប្បន្នភាពប្រវត្តិរូបដោយជោគជ័យ។',
  'Password changed successfully.':
      'បានប្ដូរពាក្យសម្ងាត់ដោយជោគជ័យ។',
  'Logout failed. Please try again.':
      'ការចាកចេញបានបរាជ័យ។ សូមព្យាយាមម្ដងទៀត។',

  'Analyzing with AI': 'កំពុងវិភាគដោយ AI',
  'Processing image...': 'កំពុងដំណើរការរូបភាព...',
  'Reading text (OCR)...': 'កំពុងអានអត្ថបទ (OCR)...',
  'Extracting receipt data...':
      'កំពុងស្រង់ទិន្នន័យវិក្កយបត្រ...',
  'Structuring information...': 'កំពុងរៀបចំព័ត៌មាន...',
  'Analysis failed': 'ការវិភាគបានបរាជ័យ',
  'Analysis complete!': 'ការវិភាគបានបញ្ចប់!',
  'Analyzing...': 'កំពុងវិភាគ...',
  'Back and Try Again': 'ត្រឡប់ក្រោយ ហើយព្យាយាមម្ដងទៀត',
  'Continue': 'បន្ត',
  'Try Again': 'ព្យាយាមម្ដងទៀត',


  'Extracted Result': 'លទ្ធផលដែលបានស្រង់ចេញ',
  'Enter Merchant Name': 'បញ្ចូលឈ្មោះហាង',
  'Review your receipt information':
      'ពិនិត្យព័ត៌មានវិក្កយបត្ររបស់អ្នក',
  'Item name': 'ឈ្មោះមុខទំនិញ',
  'Subtotal': 'សរុបរង',
  'Tax': 'ពន្ធ',
  'Discount': 'បញ្ចុះតម្លៃ',
  'Tip': 'ប្រាក់ធីប',
  'Receipt ID': 'លេខសម្គាល់វិក្កយបត្រ',
  'Not saved yet': 'មិនទាន់រក្សាទុកទេ',
  'Add': 'បន្ថែម',
  'Save Receipt': 'រក្សាទុកវិក្កយបត្រ',
  'Extracted with AI': 'ស្រង់ទិន្នន័យដោយ AI',
  'Review the information and save it.':
      'ពិនិត្យព័ត៌មាន រួចរក្សាទុក។',

  'At least one item is required.':
      'ត្រូវមានមុខទំនិញយ៉ាងតិចមួយ។',
  'Please enter merchant name.': 'សូមបញ្ចូលឈ្មោះហាង។',
  'Please enter date in YYYY-MM-DD format.':
      'សូមបញ្ចូលកាលបរិច្ឆេទតាមទម្រង់ YYYY-MM-DD។',
  'Please add at least one receipt item.':
      'សូមបន្ថែមមុខទំនិញយ៉ាងតិចមួយ។',
  'Please enter all item names.':
      'សូមបញ្ចូលឈ្មោះមុខទំនិញទាំងអស់។',
  'Please enter valid quantity and price.':
      'សូមបញ្ចូលចំនួន និងតម្លៃឱ្យបានត្រឹមត្រូវ។',
  'Tax, discount and tip cannot be negative.':
      'ពន្ធ ការបញ្ចុះតម្លៃ និងប្រាក់ធីប មិនអាចជាចំនួនអវិជ្ជមានបានទេ។',
  'Discount is greater than the receipt amount.':
      'ការបញ្ចុះតម្លៃធំជាងចំនួនទឹកប្រាក់វិក្កយបត្រ។',
  'Receipt file token is missing or invalid. Please scan again.':
      'លេខសម្គាល់ឯកសារវិក្កយបត្របាត់ ឬមិនត្រឹមត្រូវ។ សូមស្កេនម្ដងទៀត។',
  'Receipt saved, but server did not return receipt ID.':
      'បានរក្សាទុកវិក្កយបត្រ ប៉ុន្តែ Server មិនបានបញ្ជូនលេខសម្គាល់មកវិញទេ។',
  'Unable to save receipt.':
      'មិនអាចរក្សាទុកវិក្កយបត្របានទេ។',

  'Last Month': 'ខែមុន',
  'This Year': 'ឆ្នាំនេះ',
  'Monthly Spending': 'ចំណាយប្រចាំខែ',
  'Spending by Merchant': 'ចំណាយតាមហាង',
  'No receipts': 'មិនមានវិក្កយបត្រទេ',
  'No receipts in this period':
      'មិនមានវិក្កយបត្រក្នុងរយៈពេលនេះទេ',
  'Unknown Merchant': 'មិនស្គាល់ហាង',
  'Others': 'ផ្សេងៗ',
  'TOTAL': 'សរុប',
  'Could not load analytics':
      'មិនអាចទាញយកទិន្នន័យស្ថិតិបានទេ',

  'Unknown date': 'មិនស្គាល់កាលបរិច្ឆេទ',
  'Jan': 'មករា',
  'Feb': 'កុម្ភៈ',
  'Mar': 'មីនា',
  'Apr': 'មេសា',
  'May': 'ឧសភា',
  'Jun': 'មិថុនា',
  'Jul': 'កក្កដា',
  'Aug': 'សីហា',
  'Sep': 'កញ្ញា',
  'Oct': 'តុលា',
  'Nov': 'វិច្ឆិកា',
  'Dec': 'ធ្នូ',
  'Receipt History': 'ប្រវត្តិវិក្កយបត្រ',
  'Search receipts...': 'ស្វែងរកវិក្កយបត្រ...',
  'Receipt Details': 'ព័ត៌មានលម្អិតវិក្កយបត្រ',
  'No receipt items available':
      'មិនមានមុខទំនិញក្នុងវិក្កយបត្រនេះទេ',
  'Could not load receipts':
      'មិនអាចទាញយកវិក្កយបត្របានទេ',

  'Receipt Detail': 'ព័ត៌មានលម្អិតវិក្កយបត្រ',
  'Saved': 'បានរក្សាទុក',
  'Export(PDF)': 'នាំចេញជា PDF',
  'Could not export PDF': 'មិនអាចនាំចេញ PDF បានទេ',

  

  'Review & Edit': 'ពិនិត្យ និងកែសម្រួល',
  'Merchant': 'ឈ្មោះហាង',
  'Enter merchant name': 'បញ្ចូលឈ្មោះហាង',
  'Select receipt date': 'ជ្រើសរើសកាលបរិច្ឆេទវិក្កយបត្រ',
  'Edit Item': 'កែសម្រួលទំនិញ',
  'Item Name': 'ឈ្មោះទំនិញ',
  'Quantity': 'ចំនួន',
  'Unit Price': 'តម្លៃក្នុងមួយឯកតា',
  'Please enter valid item details.':
      'សូមបញ្ចូលព័ត៌មានទំនិញឱ្យបានត្រឹមត្រូវ។',
  'Please add at least one item.':
      'សូមបន្ថែមទំនិញយ៉ាងហោចណាស់មួយមុខ។',
  'Enter a merchant and at least one item.':
      'សូមបញ្ចូលឈ្មោះហាង និងទំនិញយ៉ាងហោចណាស់មួយមុខ។',
  'Qty': 'ចំនួន',
  'items': 'មុខ',
  'Edit item': 'កែសម្រួលទំនិញ',
  'Delete item': 'លុបទំនិញ',
  'Tax (7%)': 'ពន្ធ (7%)',

  'Take Photo': 'ថតរូប',
  'Use camera to capture receipt':
      'ប្រើកាមេរ៉ាដើម្បីថតវិក្កយបត្រ',
  'Choose from Gallery': 'ជ្រើសរើសពីវិចិត្រសាល',
  'Select an image from your device':
      'ជ្រើសរើសរូបភាពពីឧបករណ៍របស់អ្នក',
  'Selected Receipt': 'វិក្កយបត្រដែលបានជ្រើសរើស',
  'Could not display image': 'មិនអាចបង្ហាញរូបភាពបានទេ',
  'Remove Image': 'លុបរូបភាព',
  'Use This Image': 'ប្រើរូបភាពនេះ',
  'Supported files': 'ប្រភេទឯកសារដែលគាំទ្រ',
  'JPG, PNG and other image formats supported by the device picker.':
      'គាំទ្ររូបភាពប្រភេទ JPG, PNG និងទម្រង់រូបភាពផ្សេងទៀតដែលឧបករណ៍គាំទ្រ។',
  'Unable to select image': 'មិនអាចជ្រើសរើសរូបភាពបានទេ',
};
