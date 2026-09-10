// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTagline => 'Humanitarian Services';

  @override
  String get login => 'Login';

  @override
  String get signup => 'Create Account';

  @override
  String get or => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get fullName => 'Full Name';

  @override
  String get fullNameHint => 'Enter your full name';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'example@email.com';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get pleaseEnterFullName => 'Please enter your name';

  @override
  String get pleaseEnterEmail => 'Please enter your email';

  @override
  String get invalidEmailFormat => 'Invalid email format';

  @override
  String get pleaseEnterPassword => 'Please enter your password';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get invalidCredentials => 'Incorrect email or password';

  @override
  String get emailAlreadyInUse => 'This email is already in use';

  @override
  String get networkError => 'Check your internet connection and try again';

  @override
  String get genericError => 'Something went wrong, please try again';

  @override
  String get pleaseEnterEmailFirst => 'Please enter your email first';

  @override
  String get passwordResetSent =>
      'A password reset link has been sent to your email';

  @override
  String get loadingLocation => 'Getting your location...';

  @override
  String get locationServiceDisabled => 'Please enable location services';

  @override
  String get locationPermissionDenied => 'Location permission was denied';

  @override
  String get locationPermissionDeniedForever =>
      'Location permission is permanently denied. Please enable it from app settings';

  @override
  String get retry => 'Retry';

  @override
  String get recenterMap => 'My location';

  @override
  String get locationTimeout =>
      'Getting your location is taking too long. Check GPS and try again';

  @override
  String get enableLocation => 'Enable Location';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get tabMap => 'Map';

  @override
  String get tabServices => 'Services';

  @override
  String get tabReport => 'Report';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get addService => 'Add Service';

  @override
  String get serviceName => 'Service Name';

  @override
  String get serviceNameHint => 'Enter service name';

  @override
  String get category => 'Service Type';

  @override
  String get categoryWater => 'Water';

  @override
  String get categoryFood => 'Food';

  @override
  String get categoryMedical => 'Medical';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryDanger => 'Danger Zone';

  @override
  String get status => 'Status';

  @override
  String get statusWorking => 'Working';

  @override
  String get statusNotWorking => 'Not Working';

  @override
  String get location => 'Location';

  @override
  String get usingCurrentLocation => 'Using your current location';

  @override
  String get customLocationSelected => 'Custom location selected';

  @override
  String get submit => 'Submit';

  @override
  String get pleaseEnterServiceName => 'Please enter the service name';

  @override
  String get pleaseSelectCategory => 'Please select a service type';

  @override
  String get serviceAddedSuccess => 'Service added successfully';

  @override
  String get serviceAddedOffline =>
      'You\'re offline — the service will be sent automatically once you\'re back online';

  @override
  String get useCurrentLocation => 'Use current location';

  @override
  String get pickOnMap => 'Pick on map';

  @override
  String get pickLocation => 'Pick Location';

  @override
  String get confirmLocation => 'Confirm Location';

  @override
  String get changeLocation => 'Change location';

  @override
  String get dangerRadius => 'Danger zone radius';

  @override
  String get meters => 'meters';

  @override
  String get searchHint => 'Search services...';

  @override
  String get filterAll => 'All';

  @override
  String get noResults => 'No services found';

  @override
  String get distanceAny => 'Any distance';

  @override
  String get distanceUnder1km => '< 1 km';

  @override
  String get distanceUnder2km => '< 2 km';

  @override
  String get distanceUnder5km => '< 5 km';

  @override
  String get selectService => 'Select Service';

  @override
  String get chooseService => 'Choose a service';

  @override
  String get reportType => 'Report Type';

  @override
  String get reportTypeNotWorking => 'Not working';

  @override
  String get reportTypeWrongLocation => 'Wrong location';

  @override
  String get reportTypeDoesNotExist => 'Does not exist';

  @override
  String get description => 'Description';

  @override
  String get descriptionHint => 'Describe the issue...';

  @override
  String get submitReport => 'Submit Report';

  @override
  String get pleaseSelectService => 'Please select a service';

  @override
  String get pleaseSelectReportType => 'Please select a report type';

  @override
  String get reportSubmittedSuccess => 'Report submitted successfully';

  @override
  String get reportSubmittedOffline =>
      'You\'re offline — the report will be sent automatically once you\'re back online';

  @override
  String get youAreOffline => 'You\'re offline — showing saved data';

  @override
  String get signOut => 'Sign Out';

  @override
  String get confirmSignOutTitle => 'Sign out?';

  @override
  String get confirmSignOutMessage =>
      'You\'ll need to log in again to use the app.';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get unapprove => 'Unapprove';

  @override
  String get remove => 'Remove';

  @override
  String get verified => 'Verified';

  @override
  String get rejectedBadge => 'Rejected';

  @override
  String get confirmRemoveTitle => 'Remove this service?';

  @override
  String get confirmRemoveMessage => 'This cannot be undone.';

  @override
  String get cancel => 'Cancel';

  @override
  String get serviceApproved => 'Service approved';

  @override
  String get serviceRejected => 'Service rejected';

  @override
  String get serviceUnapproved => 'Approval reverted';

  @override
  String get serviceRemoved => 'Service removed';
}
