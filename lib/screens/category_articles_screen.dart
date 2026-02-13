import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _primary = Color(0xFFEC1349);
const Color _backgroundLight = Color(0xFFFCFAFB);
const Color _textDark = Color(0xFF1A0D10);
const Color _textMuted = Color(0xFF64748B);
const Color _softBlush = Color(0xFFFCE4E6);

/// Articles and reads for a single Health Library category.
/// Opened when user taps a category (Nutrition, Mindful Wellness, etc.) on the Insights screen.
class CategoryArticlesScreen extends StatelessWidget {
  final String categoryId;
  final String categoryTitle;

  const CategoryArticlesScreen({
    super.key,
    required this.categoryId,
    required this.categoryTitle,
  });

  /// All library articles (used by Insights search).
  static const List<Map<String, String>> allArticles = [
    {'categoryId': 'reproductive', 'title': 'Understanding Your Menstrual Cycle', 'description': 'Phases, hormones, and what\'s normal.', 'url': 'https://www.womenshealth.gov/menstrual-cycle'},
    {'categoryId': 'reproductive', 'title': 'Understanding Ovulation Signs', 'description': 'Learn the bio-signals when you are most fertile.', 'url': 'https://www.womenshealth.gov/menstrual-cycle/your-menstrual-cycle'},
    {'categoryId': 'reproductive', 'title': 'Reproductive Health Basics', 'description': 'Fertility, contraception, and wellness overview.', 'url': 'https://www.womenshealth.gov/topics/reproductive-health'},
    {'categoryId': 'reproductive', 'title': 'PCOS and Irregular Cycles', 'description': 'What PCOS is and when to seek care.', 'url': 'https://www.womenshealth.gov/a-z-topics/polycystic-ovary-syndrome'},
    {'categoryId': 'reproductive', 'title': 'Endometriosis: Signs and Support', 'description': 'Understanding endometriosis and treatment options.', 'url': 'https://www.womenshealth.gov/a-z-topics/endometriosis'},
    {'categoryId': 'cycle_care', 'title': 'Period Symptoms and When to See a Doctor', 'description': 'Common symptoms and signs that warrant a visit.', 'url': 'https://www.womenshealth.gov/menstrual-cycle/period-problems'},
    {'categoryId': 'cycle_care', 'title': 'Tracking Your Cycle', 'description': 'How to track and interpret your cycle.', 'url': 'https://www.womenshealth.gov/menstrual-cycle'},
    {'categoryId': 'cycle_care', 'title': 'Cycle Care Basics', 'description': 'Taking care of your body through each phase.', 'url': 'https://www.healthline.com/health/womens-health'},
    {'categoryId': 'nutrition', 'title': 'Iron-Rich Recipes for Your Period', 'description': 'Combat fatigue with iron-dense meal ideas.', 'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period'},
    {'categoryId': 'nutrition', 'title': 'Nutrition and Your Cycle', 'description': 'How diet supports energy and mood.', 'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period'},
    {'categoryId': 'nutrition', 'title': 'Foods That Help With Period Cramps', 'description': 'Evidence-based nutrition for menstrual comfort.', 'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period'},
    {'categoryId': 'nutrition', 'title': 'Magnesium and Your Cycle', 'description': 'How magnesium supports mood, sleep, and cramps.', 'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period'},
    {'categoryId': 'mindful', 'title': 'Mental Health and the Menstrual Cycle', 'description': 'Mood, anxiety, and cycle-related support.', 'url': 'https://www.womenshealth.gov/mental-health'},
    {'categoryId': 'mindful', 'title': 'Mindful Wellness During Your Cycle', 'description': 'Stress relief and self-care through the phases.', 'url': 'https://www.healthline.com/health/womens-health'},
    {'categoryId': 'mindful', 'title': 'Sleep and Your Cycle', 'description': 'How your cycle affects sleep and what helps.', 'url': 'https://www.womenshealth.gov/mental-health/good-mental-health/sleep-and-your-health'},
    {'categoryId': 'hormonal', 'title': 'Hormones and Your Menstrual Cycle', 'description': 'Estrogen, progesterone, and how they affect you.', 'url': 'https://www.womenshealth.gov/menstrual-cycle'},
    {'categoryId': 'hormonal', 'title': 'Hormonal Balance and Diet', 'description': 'Nutrition that supports hormonal health.', 'url': 'https://www.healthline.com/health/hormonal-imbalance'},
    {'categoryId': 'hormonal', 'title': 'Understanding PMS', 'description': 'Causes, symptoms, and management.', 'url': 'https://www.womenshealth.gov/menstrual-cycle/premenstrual-syndrome'},
    {'categoryId': 'cycle_fitness', 'title': 'Cycle Syncing Your Workouts', 'description': 'Align exercise with your hormonal shifts.', 'url': 'https://www.healthline.com/health/exercise-during-period'},
    {'categoryId': 'cycle_fitness', 'title': 'Exercise and Menstruation', 'description': 'Safe and helpful ways to move during your period.', 'url': 'https://www.healthline.com/health/exercise-during-period'},
    {'categoryId': 'cycle_fitness', 'title': 'Best Exercises for Each Cycle Phase', 'description': 'Tailor your fitness to your phase.', 'url': 'https://www.healthline.com/health/exercise-during-period'},
  ];

  List<Map<String, String>> get _articles => allArticles
      .where((a) => a['categoryId'] == categoryId)
      .toList();

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link. Try copying in a browser: $url')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link. Check your browser or try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final articles = _articles;
    return Scaffold(
      backgroundColor: _backgroundLight,
      appBar: AppBar(
        backgroundColor: _backgroundLight.withValues(alpha: 0.95),
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _primary.withValues(alpha: 0.2)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
            ),
            child: const Icon(Icons.chevron_left, color: _primary, size: 26),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          categoryTitle,
          style: GoogleFonts.newsreader(fontSize: 20, fontWeight: FontWeight.bold, color: _textDark),
        ),
        centerTitle: true,
      ),
      body: articles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No articles in this category yet. Check back soon.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.newsreader(fontSize: 16, color: _textMuted),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemCount: articles.length,
              itemBuilder: (context, index) {
                final a = articles[index];
                final title = a['title']!;
                final description = a['description']!;
                final url = a['url']!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    elevation: 0,
                    child: InkWell(
                      onTap: () => _openUrl(context, url),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: _softBlush,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.article_outlined, color: _primary.withValues(alpha: 0.8), size: 28),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: GoogleFonts.newsreader(fontSize: 15, fontWeight: FontWeight.bold, color: _textDark, height: 1.25),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    description,
                                    style: GoogleFonts.newsreader(fontSize: 13, color: _textMuted),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        'Read article',
                                        style: GoogleFonts.newsreader(fontSize: 12, fontWeight: FontWeight.bold, color: _primary),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right, color: _primary, size: 18),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
