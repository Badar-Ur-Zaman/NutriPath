import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static Future<void> initializeFromEnv() async {
    await dotenv.load(fileName: '.env', isOptional: true);

    final supabaseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        'Missing Supabase configuration. Copy .env.example to .env and set '
        'SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }

    final parsedUrl = Uri.tryParse(supabaseUrl);
    final host = parsedUrl?.host.toLowerCase() ?? '';

    if (parsedUrl == null ||
        !parsedUrl.hasScheme ||
        host.isEmpty ||
        host == 'supabase.com' ||
        host == 'www.supabase.com') {
      throw StateError(
        'Invalid SUPABASE_URL. Use your project API URL from Supabase, '
        'for example https://your-project-ref.supabase.co, not https://supabase.com.',
      );
    }

    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
}
