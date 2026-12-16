class CloudinaryConfig {
  static const String cloudName = 'dmcypujd';
  // Configured unsigned upload preset for mobile uploads without exposing API secret
  static const String uploadPreset = 'dmcypujd';

  static String get uploadUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
}
