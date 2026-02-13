import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const Color accentRose = Color(0xFFFB7185);
const Color blushMedium = Color(0xFFFFE4E6);
const Color backgroundLight = Color(0xFFFFF9F9);

/// Curated reads on menstrual and reproductive health. Bell icon on home opens this.
class ReadsScreen extends StatelessWidget {
  const ReadsScreen({super.key});

  static const List<Map<String, String>> _articles = [
    {
      'title': 'Understanding Your Menstrual Cycle',
      'description': 'Phases, hormones, and what’s normal. Learn how to track and interpret your cycle.',
      'url': 'https://www.womenshealth.gov/menstrual-cycle',
    },
    {
      'title': 'Period Symptoms and When to See a Doctor',
      'description': 'Common symptoms, PMS, and signs that warrant a doctor’s visit.',
      'url': 'https://www.womenshealth.gov/menstrual-cycle/period-problems',
    },
    {
      'title': 'Reproductive Health Basics',
      'description': 'Fertility, contraception, and reproductive wellness overview.',
      'url': 'https://www.womenshealth.gov/topics/reproductive-health',
    },
    {
      'title': 'Nutrition and Your Cycle',
      'description': 'How diet can support energy, mood, and symptoms across your cycle.',
      'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period',
    },
    {
      'title': 'Exercise and Menstruation',
      'description': 'Safe and helpful ways to move during your period and each phase.',
      'url': 'https://www.healthline.com/health/exercise-during-period',
    },
    {
      'title': 'Mental Health and the Menstrual Cycle',
      'description': 'Mood, anxiety, and cycle-related mental health support.',
      'url': 'https://www.womenshealth.gov/mental-health',
    },
    {
      'title': 'PCOS and Irregular Cycles',
      'description': 'What PCOS is, how it affects cycles, and when to seek care.',
      'url': 'https://www.womenshealth.gov/a-z-topics/polycystic-ovary-syndrome',
    },
    {
      'title': 'Endometriosis: Signs and Support',
      'description': 'Understanding endometriosis, pain, and treatment options.',
      'url': 'https://www.womenshealth.gov/a-z-topics/endometriosis',
    },
  ];

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
        title: const Text('Reads'),
        backgroundColor: backgroundLight,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _articles.length,
        itemBuilder: (context, index) {
          final a = _articles[index];
          final title = a['title']!;
          final description = a['description']!;
          final url = a['url']!;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: InkWell(
              onTap: () => _openUrl(url),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: blushMedium,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.article_outlined, color: accentRose, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            description,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                'Read article',
                                style: TextStyle(fontSize: 12, color: accentRose, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.open_in_new, size: 14, color: accentRose),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
