import 'package:flutter/material.dart';

/// Lightweight bilingual localization (Arabic & English) for Personal Library Manager.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  bool get isAr => languageCode == 'ar';

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ar';
    return AppStrings(code == 'en' ? 'en' : 'ar');
  }

  // Developer attribution
  String get developerLabel =>
      isAr ? 'تطوير: اسكندر العبرات' : 'Developed by Eskander AlObrat';
  String get developerTitle => isAr ? 'المطور' : 'Developer';
  String get developerName =>
      isAr ? 'اسكندر العبرات' : 'Eskander AlObrat';

  // App identity
  String get appTitle => isAr ? 'مكتبتي الشخصية' : 'Personal Library';
  String get appSubtitle => isAr
      ? 'إدارة مكتبة الألعاب والأنمي بخصوصية وأمان'
      : 'Manage your Games & Anime library privately and securely';
  String get splashLoading =>
      isAr ? 'جاري تهيئة المكتبة...' : 'Initializing library...';
  String versionLabel(String v) => isAr ? 'الإصدار $v' : 'Version $v';

  // Navigation
  String get navGames => isAr ? 'الألعاب' : 'Games';
  String get navAnime => isAr ? 'الأنمي' : 'Anime';
  String get navSettings => isAr ? 'الإعدادات' : 'Settings';
  String get addItem => isAr ? 'إضافة عنصر' : 'Add Item';
  String get addGame => isAr ? 'إضافة لعبة' : 'Add Game';
  String get addAnime => isAr ? 'إضافة أنمي' : 'Add Anime';

  // Library list & filters
  String get gamesLibrary => isAr ? 'مكتبة الألعاب' : 'Games Library';
  String get animeLibrary => isAr ? 'مكتبة الأنمي' : 'Anime Library';
  String get searchGamesHint => isAr
      ? 'ابحث في الألعاب بالاسم أو التصنيف...'
      : 'Search games by name or genre...';
  String get searchAnimeHint => isAr
      ? 'ابحث في الأنمي بالاسم أو التصنيف...'
      : 'Search anime by name or genre...';
  String get filterAndSort => isAr ? 'تصفية وترتيب' : 'Filter & Sort';
  String get quickSort => isAr ? 'فرز سريع' : 'Quick Sort';
  String get sortUpdated => isAr ? 'آخر تحديث' : 'Last Updated';
  String get sortCreated => isAr ? 'تاريخ الإضافة' : 'Date Added';
  String get sortTitle => isAr ? 'الاسم' : 'Title';
  String get sortRating => isAr ? 'التقييم' : 'Rating';
  String get ascending => isAr ? 'ترتيب تصاعدي' : 'Ascending Order';
  String get minRating => isAr ? 'الحد الأدنى للتقييم' : 'Minimum Rating';
  String get adultContent => isAr ? 'محتوى البالغين (+18)' : 'Adult Content (+18)';
  String get all => isAr ? 'الكل' : 'All';
  String get safeOnly => isAr ? 'آمن فقط' : 'Safe Only';
  String get adultOnly => isAr ? 'للبالغين فقط' : 'Adult Only';
  String get genresAndCategories => isAr ? 'التصنيفات والفئات' : 'Genres & Categories';
  String get genreMatchModeLabel => isAr ? 'مطابقة الفئات' : 'Genre Match';
  String get matchOr => isAr ? 'أي فئة (OR)' : 'Any (OR)';
  String get matchAnd => isAr ? 'جميع الفئات (AND)' : 'All (AND)';
  String get showGenres => isAr ? 'الفئات' : 'Genres';
  String get reset => isAr ? 'إعادة ضبط' : 'Reset';
  String get applyFilters => isAr ? 'تطبيق الفلاتر' : 'Apply Filters';
  String get noMatchingResults =>
      isAr ? 'لا توجد نتائج مطابقة' : 'No matching results';
  String get emptyGames => isAr ? 'قائمة الألعاب فارغة' : 'Games list is empty';
  String get emptyAnime => isAr ? 'قائمة الأنمي فارغة' : 'Anime list is empty';
  String get tryChangingFilters => isAr
      ? 'جرّب تغيير كلمات البحث أو إزالة بعض الفلاتر'
      : 'Try changing search keywords or clearing filters';
  String get startAdding => isAr
      ? 'ابدأ بإضافة أول عنصر إلى مكتبتك الشخصية'
      : 'Start by adding your first item to your personal library';
  String get resetFilters => isAr ? 'إعادة ضبط الفلاتر' : 'Reset Filters';
  String get addNewItem => isAr ? 'إضافة عنصر جديد' : 'Add New Item';

  // Item Detail
  String get itemDetails => isAr ? 'تفاصيل العنصر' : 'Item Details';
  String get itemNotFound => isAr ? 'العنصر غير موجود' : 'Item not found';
  String get gameLabel => isAr ? 'لعبة' : 'Game';
  String get animeLabel => isAr ? 'أنمي' : 'Anime';
  String get adultBadge => isAr ? '+18 للبالغين' : '+18 Adult';
  String get playGame => isAr ? 'لعب' : 'Play';
  String get openGameFolder => isAr ? 'فتح المجلد' : 'Open Folder';
  String get goToGamePath =>
      isAr ? 'الانتقال إلى ملف/مجلد اللعبة' : 'Go to Game File/Folder';
  String get goToAnimePath =>
      isAr ? 'الانتقال إلى مجلد الأنمي' : 'Go to Anime Folder';
  String get synopsis => isAr ? 'النبذة' : 'Synopsis';
  String get noSynopsis => isAr ? 'لا توجد نبذة مضافة.' : 'No synopsis added.';
  String get personalComment => isAr ? 'التعليق الشخصي' : 'Personal Comment';
  String get noComment =>
      isAr ? 'لم تضف تعليقاً شخصياً بعد.' : 'No personal comment added yet.';
  String get editConfirmTitle => isAr ? 'تأكيد التعديل' : 'Confirm Edit';
  String editConfirmBody(String title) => isAr
      ? 'هل تريد فتح وضع تعديل بيانات "$title"؟'
      : 'Open edit mode for "$title"?';
  String get yesEdit => isAr ? 'نعم، تعديل' : 'Yes, Edit';
  String get deleteItem => isAr ? 'حذف العنصر' : 'Delete Item';
  String deleteConfirmBody(String title) => isAr
      ? 'هل أنت متأكد من حذف "$title" من المكتبة؟'
      : 'Are you sure you want to delete "$title" from the library?';
  String get delete => isAr ? 'حذف' : 'Delete';
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get confirm => isAr ? 'تأكيد' : 'Confirm';
  String get save => isAr ? 'حفظ' : 'Save';
  String get versionsTitle =>
      isAr ? 'الإصدارات وتواريخ التحديث' : 'Versions & Update Dates';
  String get noVersions =>
      isAr ? 'لا توجد إصدارات مسجلة.' : 'No versions recorded.';
  String get galleryTitle =>
      isAr ? 'المحتوى الإضافي - صور اللعبة' : 'Extra Content - Game Gallery';
  String get partsTitle => isAr ? 'الأجزاء والمواسم' : 'Parts & Seasons';
  String get openPartFolder =>
      isAr ? 'فتح مجلد هذا الجزء' : 'Open Part Folder';
  String get episodesTitle => isAr ? 'الحلقات' : 'Episodes';
  String get rescan => isAr ? 'إعادة الفحص' : 'Rescan';
  String get noEpisodesFound => isAr
      ? 'لم يتم العثور على ملفات فيديو في المجلد المحدد. تأكد من ربط مجلد يحتوي على الحلقات.'
      : 'No video files found in the selected folder.';
  String get watched => isAr ? 'تمت المشاهدة' : 'Watched';
  String get unwatched => isAr ? 'لم تُشاهد' : 'Unwatched';
  String get markWatched => isAr ? 'تعيين كمُشاهد' : 'Mark as Watched';
  String get markUnwatched => isAr ? 'تعيين كغير مُشاهد' : 'Mark as Unwatched';
  String resumeFrom(String time) =>
      isAr ? 'مواصلة من $time' : 'Resume from $time';
  String get choosePlayer => isAr ? 'اختر مشغل الفيديو' : 'Choose Video Player';
  String get prevEpisode => isAr ? 'الحلقة السابقة' : 'Previous';
  String get nextEpisode => isAr ? 'الحلقة التالية' : 'Next';
  String get playbackSpeed => isAr ? 'سرعة التشغيل' : 'Playback Speed';
  String get openExternalPlayer =>
      isAr ? 'تشغيل في مشغل خارجي' : 'Open in External Player';
  String get tapGenreToSearch =>
      isAr ? 'اضغط للبحث بهذه الفئة' : 'Tap to filter by this genre';

  // Form
  String get editItemTitle => isAr ? 'تعديل العنصر' : 'Edit Item';
  String get addItemTitle => isAr ? 'إضافة عنصر جديد' : 'Add New Item';
  String get saveConfirmTitle =>
      isAr ? 'تأكيد حفظ التغييرات' : 'Confirm Save Changes';
  String saveConfirmBody(String title, bool isEdit) => isAr
      ? (isEdit
          ? 'هل تريد حفظ التغييرات على "$title"؟'
          : 'هل تريد إضافة "$title" إلى المكتبة؟')
      : (isEdit
          ? 'Save changes to "$title"?'
          : 'Add "$title" to the library?');
  String get confirmSave => isAr ? 'نعم، حفظ' : 'Yes, Save';

  // Settings
  String get settingsTitle => isAr ? 'الإعدادات' : 'Settings';
  String get appearanceAndLanguage =>
      isAr ? 'المظهر واللغة' : 'Appearance & Language';
  String get languageLabel => isAr ? 'لغة التطبيق' : 'App Language';
  String get themeSystem => isAr ? 'النظام' : 'System';
  String get themeLight => isAr ? 'فاتح' : 'Light';
  String get themeDark => isAr ? 'داكن' : 'Dark';
  String get showAdultTitle =>
      isAr ? 'إظهار تصنيفات البالغين (+18)' : 'Show Adult Categories (+18)';
  String get showAdultSubtitle => isAr
      ? 'يمكنك إخفاء العناصر المصنفة للبالغين من القوائم'
      : 'Hide adult-tagged items from library lists';
  String get animePlayerSection =>
      isAr ? 'مشغل فيديو الأنمي' : 'Anime Video Player';
  String get defaultPlayerLabel => isAr
      ? 'المشغل الافتراضي عند فتح الحلقات'
      : 'Default player when opening episodes';
  String get securitySection =>
      isAr ? 'الأمان وحماية الخصوصية' : 'Security & Privacy';
  String get dataBackupSection =>
      isAr ? 'البيانات والنسخ الاحتياطي المشفر' : 'Data & Encrypted Backups';
  String get versionInfoTitle =>
      isAr ? 'معلومات إصدار التطبيق' : 'Application Version';
  String get connected => isAr ? 'متصل' : 'Connected';
  String get disconnected => isAr ? 'غير متصل' : 'Not Connected';
  String get waitingBrowserAuth => isAr
      ? 'جاري تسجيل الدخول عبر المتصفح...\nأكمل الموافقة في المتصفح ثم عُد إلى التطبيق.'
      : 'Signing in via browser...\nComplete authorization in your browser and return to the app.';
}
