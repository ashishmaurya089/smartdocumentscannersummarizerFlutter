import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class AISummarizerService {
  final String apiKey;
  final String baseUrl;

  AISummarizerService({
    String? apiKey,
    String? baseUrl,
  })  : apiKey = apiKey ?? AppConstants.openAIApiKey,
        baseUrl = baseUrl ?? 'https://api.openai.com/v1';

  Future<Map<String, dynamic>> summarizeDocument(String ocrText) async {
    try {
      final prompt = '''
Extract the following information from this document text and return as JSON:

{
  "total_amount": <number or null>,
  "date": <date string or null>,
  "vendor_name": <string or null>,
  "tax_amount": <number or null>,
  "summary": [
    "<bullet point 1>",
    "<bullet point 2>",
    "<bullet point 3>"
  ],
  "document_type": "<invoice|bill|receipt|form|id|note|other>",
  "currency": "<currency code or null>",
  "items": [
    {"name": "<item name>", "quantity": <number>, "price": <number>}
  ]
}

Document text:
$ocrText

Return ONLY valid JSON, no other text.
''';

      final response = await http.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content': 'You are a helpful assistant that extracts structured information from documents. Always return valid JSON only.',
            },
            {
              'role': 'user',
              'content': prompt,
            },
          ],
          'temperature': 0.3,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        
        // Try to parse JSON from response
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
        if (jsonMatch != null) {
          return jsonDecode(jsonMatch.group(0)!);
        }
        
        return jsonDecode(content);
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback response if API fails
      return {
        'total_amount': null,
        'date': null,
        'vendor_name': null,
        'tax_amount': null,
        'summary': [
          'Unable to extract detailed information',
          'Please review the document manually',
        ],
        'document_type': 'other',
        'currency': null,
        'items': [],
      };
    }
  }

  // Alternative: Use Gemini API
  Future<Map<String, dynamic>> summarizeWithGemini(String ocrText) async {
    try {
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=${AppConstants.geminiApiKey}',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': '''
Extract information from this document and return JSON:
$ocrText

Return JSON with: total_amount, date, vendor_name, tax_amount, summary (3 bullet points), document_type, currency, items.
'''
                }
              ]
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['candidates'][0]['content']['parts'][0]['text'];
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
        if (jsonMatch != null) {
          return jsonDecode(jsonMatch.group(0)!);
        }
      }
      
      throw Exception('Gemini API Error');
    } catch (e) {
      return {
        'total_amount': null,
        'date': null,
        'vendor_name': null,
        'tax_amount': null,
        'summary': ['Unable to process'],
        'document_type': 'other',
      };
    }
  }
}

