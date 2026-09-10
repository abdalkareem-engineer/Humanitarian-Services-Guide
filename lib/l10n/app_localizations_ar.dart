// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTagline => 'الخدمات الإنسانية';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get signup => 'إنشاء حساب';

  @override
  String get or => 'أو';

  @override
  String get continueWithGoogle => 'الاستمرار مع جوجل';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get fullNameHint => 'أدخل اسمك الكامل';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get emailHint => 'example@email.com';

  @override
  String get password => 'كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get pleaseEnterFullName => 'الرجاء إدخال الاسم';

  @override
  String get pleaseEnterEmail => 'الرجاء إدخال البريد الإلكتروني';

  @override
  String get invalidEmailFormat => 'صيغة البريد الإلكتروني غير صحيحة';

  @override
  String get pleaseEnterPassword => 'الرجاء إدخال كلمة المرور';

  @override
  String get passwordTooShort => 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get invalidCredentials => 'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get emailAlreadyInUse => 'هذا البريد الإلكتروني مستخدم مسبقاً';

  @override
  String get networkError => 'تحقق من اتصال الإنترنت وحاول مجدداً';

  @override
  String get genericError => 'حدث خطأ، الرجاء المحاولة مرة أخرى';

  @override
  String get pleaseEnterEmailFirst => 'الرجاء إدخال البريد الإلكتروني أولاً';

  @override
  String get passwordResetSent =>
      'تم إرسال رابط إعادة التعيين إلى بريدك الإلكتروني';

  @override
  String get loadingLocation => 'جارٍ تحديد موقعك...';

  @override
  String get locationServiceDisabled => 'الرجاء تفعيل خدمة الموقع';

  @override
  String get locationPermissionDenied => 'تم رفض إذن الوصول للموقع';

  @override
  String get locationPermissionDeniedForever =>
      'إذن الموقع مرفوض بشكل دائم. الرجاء تفعيله من إعدادات التطبيق';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get recenterMap => 'موقعي';

  @override
  String get locationTimeout =>
      'تحديد موقعك بياخد وقت طويل. تأكد من GPS وحاول مجدداً';

  @override
  String get enableLocation => 'تفعيل الموقع';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get tabMap => 'الخريطة';

  @override
  String get tabServices => 'الخدمات';

  @override
  String get tabReport => 'بلاغ';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get addService => 'إضافة خدمة';

  @override
  String get serviceName => 'اسم الخدمة';

  @override
  String get serviceNameHint => 'أدخل اسم الخدمة';

  @override
  String get category => 'نوع الخدمة';

  @override
  String get categoryWater => 'مياه';

  @override
  String get categoryFood => 'غذاء';

  @override
  String get categoryMedical => 'طبي';

  @override
  String get categoryInternet => 'إنترنت';

  @override
  String get categoryDanger => 'منطقة خطر';

  @override
  String get status => 'الحالة';

  @override
  String get statusWorking => 'شغال';

  @override
  String get statusNotWorking => 'مو شغال';

  @override
  String get location => 'الموقع';

  @override
  String get usingCurrentLocation => 'باستخدام موقعك الحالي';

  @override
  String get customLocationSelected => 'تم اختيار موقع مخصص';

  @override
  String get submit => 'إرسال';

  @override
  String get pleaseEnterServiceName => 'الرجاء إدخال اسم الخدمة';

  @override
  String get pleaseSelectCategory => 'الرجاء اختيار نوع الخدمة';

  @override
  String get serviceAddedSuccess => 'تمت إضافة الخدمة بنجاح';

  @override
  String get serviceAddedOffline =>
      'أنت غير متصل — رح تترسل الخدمة تلقائياً أول ما يرجع النت';

  @override
  String get useCurrentLocation => 'استخدم موقعي الحالي';

  @override
  String get pickOnMap => 'اختر من الخريطة';

  @override
  String get pickLocation => 'اختيار الموقع';

  @override
  String get confirmLocation => 'تأكيد الموقع';

  @override
  String get changeLocation => 'تغيير الموقع';

  @override
  String get dangerRadius => 'نطاق منطقة الخطر';

  @override
  String get meters => 'متر';

  @override
  String get searchHint => 'ابحث عن خدمة...';

  @override
  String get filterAll => 'الكل';

  @override
  String get noResults => 'ما في خدمات مطابقة';

  @override
  String get distanceAny => 'أي مسافة';

  @override
  String get distanceUnder1km => '< 1 كم';

  @override
  String get distanceUnder2km => '< 2 كم';

  @override
  String get distanceUnder5km => '< 5 كم';

  @override
  String get selectService => 'اختر الخدمة';

  @override
  String get chooseService => 'اختر خدمة';

  @override
  String get reportType => 'نوع البلاغ';

  @override
  String get reportTypeNotWorking => 'مو شغال';

  @override
  String get reportTypeWrongLocation => 'موقع خاطئ';

  @override
  String get reportTypeDoesNotExist => 'غير موجود';

  @override
  String get description => 'الوصف';

  @override
  String get descriptionHint => 'صف المشكلة...';

  @override
  String get submitReport => 'إرسال البلاغ';

  @override
  String get pleaseSelectService => 'الرجاء اختيار خدمة';

  @override
  String get pleaseSelectReportType => 'الرجاء اختيار نوع البلاغ';

  @override
  String get reportSubmittedSuccess => 'تم إرسال البلاغ بنجاح';

  @override
  String get reportSubmittedOffline =>
      'أنت غير متصل — رح يترسل البلاغ تلقائياً أول ما يرجع النت';

  @override
  String get youAreOffline => 'أنت غير متصل — بنعرضلك آخر بيانات محفوظة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get confirmSignOutTitle => 'تسجيل الخروج؟';

  @override
  String get confirmSignOutMessage =>
      'رح تحتاج تسجّل دخول من جديد لاستخدام التطبيق.';

  @override
  String get approve => 'موافقة';

  @override
  String get reject => 'رفض';

  @override
  String get unapprove => 'إلغاء الاعتماد';

  @override
  String get remove => 'حذف';

  @override
  String get verified => 'موثّق';

  @override
  String get rejectedBadge => 'مرفوضة';

  @override
  String get confirmRemoveTitle => 'حذف هاي الخدمة؟';

  @override
  String get confirmRemoveMessage => 'ما بينرجع الإجراء ده.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get serviceApproved => 'تمت الموافقة على الخدمة';

  @override
  String get serviceRejected => 'تم رفض الخدمة';

  @override
  String get serviceUnapproved => 'تم إلغاء الاعتماد';

  @override
  String get serviceRemoved => 'تم حذف الخدمة';
}
