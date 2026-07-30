import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/emailjs_config.dart';

class RegistrationException implements Exception {
  const RegistrationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RegistrationService {
  RegistrationService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri _endpoint =
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

  final http.Client _client;

  Future<void> submit({
    required String name,
    required String profession,
    required String email,
  }) async {
    if (!EmailJsConfig.isConfigured) {
      throw const RegistrationException(
        'EmailJS n’est pas encore configuré pour cette version.',
      );
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final cleanName = name.trim();
    final cleanProfession = profession.trim();
    final cleanEmail = email.trim().toLowerCase();

    final response = await _client
        .post(
          _endpoint,
          headers: const <String, String>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(<String, dynamic>{
            'service_id': EmailJsConfig.serviceId,
            'template_id': EmailJsConfig.templateId,
            'user_id': EmailJsConfig.publicKey,
            'template_params': <String, String>{
              // Variables utilisées dans le modèle EmailJS configuré.
              'name': cleanName,
              'profession': cleanProfession,
              'email': cleanEmail,
              'date': now,
              'title': 'Nouvelle inscription DroneAtlas',

              // Alias conservés pour faciliter une évolution future du modèle.
              'to_email': EmailJsConfig.receiverEmail,
              'user_name': cleanName,
              'user_profession': cleanProfession,
              'user_email': cleanEmail,
              'reply_to': cleanEmail,
              'application_name': 'DroneAtlas Academy',
              'submitted_at': now,
              'message':
                  'Nouvel utilisateur DroneAtlas Academy : $cleanName, '
                  '$cleanProfession, $cleanEmail.',
            },
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final details = response.body.trim();
      throw RegistrationException(
        details.isEmpty
            ? 'EmailJS a refusé l’envoi du profil.'
            : 'EmailJS : $details',
      );
    }
  }

  void dispose() => _client.close();
}
