import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:period_tracking/screens/category_articles_screen.dart';
import 'package:period_tracking/view_models/home_view_model.dart';
import 'package:url_launcher/url_launcher.dart';

// Theme colors (primary, berry, lavender, blush, soft-*)
const Color _primary = Color(0xFFEC1349);
const Color _berry = Color(0xFF8A2B4B);
const Color _lavender = Color(0xFF9B8DAE);
const Color _blush = Color(0xFFFFF5F6);
const Color _softBlush = Color(0xFFFCE4E6);
const Color _softBerry = Color(0xFFF3E1E7);
const Color _softLavender = Color(0xFFEEE9F3);
const Color _backgroundLight = Color(0xFFFCFAFB);
const Color _mindfulBg = Color(0xFFFDF2F2);
const Color _textDark = Color(0xFF1A0D10);
const Color _textMuted = Color(0xFF64748B);

/// Health Library: Daily Wisdom, Explore Categories, Curated articles (real URLs).
/// Shown as the Insights tab and when opening the bell (Library).
class InsightsScreen extends StatefulWidget {
  final String? overrideMemberId;

  const InsightsScreen({super.key, this.overrideMemberId});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  /// Category id → display name for search results.
  static const Map<String, String> _categoryTitles = {
    'reproductive': 'Reproductive Health',
    'cycle_care': 'Cycle Care',
    'nutrition': 'Nutrition Guides',
    'mindful': 'Mindful Wellness',
    'hormonal': 'Hormonal Balance',
    'cycle_fitness': 'Cycle Fitness',
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Daily Wisdom tips by cycle phase (member viewing their own Library).
  static const Map<String, List<Map<String, String>>> _dailyTipsByPhase = {
    'Menstrual Phase': [
      {'headline': 'Rest During Your Period', 'quote': 'Light movement like walking or stretching can ease cramps. Listen to your body.'},
      {'headline': 'Iron & Hydration', 'quote': 'Focus on iron-rich foods and plenty of water to support energy and replace what you lose.'},
      {'headline': 'Be Kind to Yourself', 'quote': 'Your body is doing important work. Rest when you need to and skip the guilt.'},
    ],
    'Follicular Phase': [
      {'headline': 'Rising Energy', 'quote': 'Estrogen is climbing. It\'s a great time for higher-intensity workouts and new projects.'},
      {'headline': 'Cycle Syncing', 'quote': 'Use this energetic phase for creative work, learning, and social plans.'},
      {'headline': 'Build Good Habits', 'quote': 'You may feel more motivated now. Lock in a habit you want to keep all cycle.'},
    ],
    'Ovulation Phase': [
      {'headline': 'Peak Energy', 'quote': 'You may feel a peak in energy and confidence. Plan important tasks or social time.'},
      {'headline': 'Stay Hydrated', 'quote': 'Support your body with plenty of water and balanced meals during this active phase.'},
      {'headline': 'Your Fertile Window', 'quote': 'If relevant to you, this is when fertility is highest. Take care of your overall health.'},
    ],
    'Luteal Phase': [
      {'headline': 'Optimizing Luteal Hydration', 'quote': 'Aim for 2L of mineral-rich water today to reduce bloating and brain fog.'},
      {'headline': 'Gentle Movement', 'quote': 'Progesterone may make you feel more inward. Strength training and yoga often feel good now.'},
      {'headline': 'Magnesium & Rest', 'quote': 'Magnesium-rich foods and enough sleep can ease PMS symptoms. Listen to your body.'},
    ],
  };

  /// Fallback when phase is unknown (e.g. guest, partner view, or no cycle data).
  static const List<Map<String, String>> _defaultTips = [
    {'headline': 'Track Your Cycle', 'quote': 'Log your period and symptoms so the app can show phase-based tips and insights.'},
    {'headline': 'Daily Wisdom', 'quote': 'Check back here for tips that change with your cycle phase once you\'ve logged your data.'},
  ];

  static const List<Map<String, String>> _curatedArticles = [
    {
      'tag': 'Nutrition',
      'title': 'Iron-Rich Recipes',
      'description': 'Combat fatigue during your period.',
      'url': 'https://www.healthline.com/health/womens-health/what-to-eat-during-period',
      'imageUrl': 'https://lh3.googleusercontent.com/aida-public/AB6AXuCLdUm8dsBKlVDxE6Q39SbTWGvrAY41POBAYF43Cn3orJrxmCM1WMb6SWi9AZRR0sGmAoCm6AuGE1zl_p5uoCcPht9ZcCHyhbaz77LphLw7F8iLAg2A2t9HSEsKqSpnpUJot6ZIUtDrFvaTHG6qn-ANkWjEktgsNej2AnCxjGKjxdcqv1yzK0GD4efYKxx0NymgwSG0tuCpDXjJB5UbkkhcXNAo0EQJUpFOBS7h47bC8qt9Te4NQSamhOpQTYNvj1ygQu7_n--Ds5iG',
    },
    {
      'tag': 'Cycle Wellness',
      'title': 'Cycle Syncing Your Workouts',
      'description': 'Align exercise with your hormonal shifts for better energy.',
      'url': 'https://www.healthline.com/health/exercise-during-period',
      'imageUrl': '',
    },
    {
      'tag': 'Reproductive Health',
      'title': 'Understanding Ovulation Signs',
      'description': 'Learn the bio-signals your body sends when you are most fertile.',
      'url': 'https://www.womenshealth.gov/menstrual-cycle/your-menstrual-cycle',
      'imageUrl': '',
    },
  ];

  /// Returns the Daily Wisdom tip for the current context (phase-based for member, default otherwise).
  Map<String, String> _getDailyWisdomTip() {
    if (widget.overrideMemberId != null) {
      // Partner viewing: we don't have member's cycle data, use default
      final list = _defaultTips;
      return list[DateTime.now().day % list.length];
    }
    final displayData = HomeViewModel().getDisplayData();
    final phase = displayData.cyclePhase;
    final list = _dailyTipsByPhase[phase];
    if (list != null && list.isNotEmpty) {
      return list[DateTime.now().day % list.length];
    }
    return _defaultTips[DateTime.now().day % _defaultTips.length];
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link. Try copying in a browser: $url')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link. Check your browser or try again.')),
        );
      }
    }
  }

  List<Map<String, dynamic>> _getSearchResults() {
    if (_searchQuery.trim().isEmpty) return [];
    final q = _searchQuery.trim().toLowerCase();
    final seenUrls = <String>{};
    final results = <Map<String, dynamic>>[];

    void addIfMatches(String title, String desc, String url, String category, [String? extra]) {
      if (seenUrls.contains(url)) return;
      final t = title.toLowerCase();
      final d = desc.toLowerCase();
      final c = category.toLowerCase();
      final e = (extra ?? '').toLowerCase();
      if (t.contains(q) || d.contains(q) || c.contains(q) || e.contains(q)) {
        seenUrls.add(url);
        results.add({'title': title, 'description': desc, 'url': url, 'category': category});
      }
    }

    for (final a in _curatedArticles) {
      addIfMatches(
        a['title'] ?? '',
        a['description'] ?? '',
        a['url'] ?? '',
        a['tag'] ?? '',
      );
    }
    for (final a in CategoryArticlesScreen.allArticles) {
      final catTitle = _categoryTitles[a['categoryId'] ?? ''] ?? a['categoryId'] ?? '';
      addIfMatches(
        a['title'] ?? '',
        a['description'] ?? '',
        a['url'] ?? '',
        catTitle,
      );
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final tip = _getDailyWisdomTip();
    final searchResults = _getSearchResults();
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: _backgroundLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            _buildHeader(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildSearchBar(),
                    const SizedBox(height: 16),
                    if (isSearching) ...[
                      Text(
                        searchResults.isEmpty
                            ? 'No results for "$_searchQuery"'
                            : '${searchResults.length} result${searchResults.length == 1 ? '' : 's'}',
                        style: GoogleFonts.newsreader(fontSize: 14, color: _textMuted),
                      ),
                      const SizedBox(height: 12),
                      if (searchResults.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Center(
                            child: Text(
                              'Try another term, e.g. period, nutrition, exercise, PMS',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.newsreader(fontSize: 14, color: _textMuted),
                            ),
                          ),
                        )
                      else
                        ...searchResults.map(_buildSearchResultCard),
                      const SizedBox(height: 120),
                    ] else ...[
                      _buildDailyWisdomCard(tip['headline']!, tip['quote']!),
                      const SizedBox(height: 40),
                      _buildExploreCategoriesHeader(),
                      const SizedBox(height: 16),
                      _buildCategoriesGrid(),
                      const SizedBox(height: 40),
                      _buildCuratedSectionTitle(),
                      const SizedBox(height: 16),
                      ..._curatedArticles.map(_buildCuratedCard),
                      const SizedBox(height: 120),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Search articles and topics...',
        hintStyle: GoogleFonts.newsreader(fontSize: 14, color: _textMuted),
        prefixIcon: const Icon(Icons.search, color: _primary, size: 22),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: _textMuted, size: 20),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _primary.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _primary.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      style: GoogleFonts.newsreader(fontSize: 15, color: _textDark),
    );
  }

  Widget _buildSearchResultCard(Map<String, dynamic> item) {
    final title = item['title'] as String? ?? '';
    final description = item['description'] as String? ?? '';
    final url = item['url'] as String? ?? '';
    final category = item['category'] as String? ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: 0,
        child: InkWell(
          onTap: () => _openUrl(url),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _softBlush,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.article_outlined, color: _primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (category.isNotEmpty)
                        Text(
                          category,
                          style: GoogleFonts.newsreader(fontSize: 11, fontWeight: FontWeight.w600, color: _primary),
                        ),
                      if (category.isNotEmpty) const SizedBox(height: 4),
                      Text(
                        title,
                        style: GoogleFonts.newsreader(fontSize: 15, fontWeight: FontWeight.w600, color: _textDark),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.newsreader(fontSize: 13, color: _textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 12, color: _textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SliverAppBar(
      floating: true,
      pinned: false,
      backgroundColor: _backgroundLight.withValues(alpha: 0.8),
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: IconButton(
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _primary.withValues(alpha: 0.2)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
            ),
            child: const Icon(Icons.chevron_left, color: _primary, size: 28),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        'Health Library',
        style: GoogleFonts.newsreader(fontSize: 24, fontWeight: FontWeight.bold, color: _textDark, letterSpacing: -0.5),
      ),
      centerTitle: false,
    );
  }

  Widget _buildDailyWisdomCard(String headline, String quote) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_softBlush, _blush],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.pink.shade200.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: _primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'DAILY WISDOM',
                style: GoogleFonts.newsreader(fontSize: 10, fontWeight: FontWeight.bold, color: _primary, letterSpacing: 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            headline,
            style: GoogleFonts.newsreader(fontSize: 20, fontWeight: FontWeight.w600, color: _textDark, height: 1.2),
          ),
          const SizedBox(height: 8),
          Text(
            '"$quote"',
            style: GoogleFonts.newsreader(fontSize: 14, fontStyle: FontStyle.italic, color: _textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildExploreCategoriesHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Explore Categories',
        style: GoogleFonts.newsreader(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark),
      ),
    );
  }

  Widget _buildCategoriesGrid() {
    final categories = <Map<String, dynamic>>[
      {'bg': _softBlush, 'iconColor': _primary, 'icon': Icons.medical_services, 'label': 'Reproductive\nHealth', 'id': 'reproductive', 'title': 'Reproductive Health'},
      {'bg': _softBerry, 'iconColor': _berry, 'icon': Icons.calendar_today, 'label': 'Cycle\nCare', 'id': 'cycle_care', 'title': 'Cycle Care'},
      {'bg': _softLavender, 'iconColor': _lavender, 'icon': Icons.restaurant, 'label': 'Nutrition\nGuides', 'id': 'nutrition', 'title': 'Nutrition Guides'},
      {'bg': _mindfulBg, 'iconColor': Colors.pink.shade400, 'icon': Icons.psychology, 'label': 'Mindful\nWellness', 'id': 'mindful', 'title': 'Mindful Wellness'},
      {'bg': _softBerry, 'iconColor': _berry, 'icon': Icons.water_drop, 'label': 'Hormonal\nBalance', 'id': 'hormonal', 'title': 'Hormonal Balance'},
      {'bg': _softLavender, 'iconColor': _lavender, 'icon': Icons.fitness_center, 'label': 'Cycle\nFitness', 'id': 'cycle_fitness', 'title': 'Cycle Fitness'},
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 20,
      crossAxisSpacing: 20,
      childAspectRatio: 0.88,
      children: categories.map((c) {
        final bg = c['bg'] as Color;
        final iconColor = c['iconColor'] as Color;
        final icon = c['icon'] as IconData;
        final label = c['label'] as String;
        final categoryId = c['id'] as String;
        final categoryTitle = c['title'] as String;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CategoryArticlesScreen(categoryId: categoryId, categoryTitle: categoryTitle),
              ),
            ),
            borderRadius: BorderRadius.circular(40),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 36),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.newsreader(fontSize: 13, fontWeight: FontWeight.bold, color: _textDark, height: 1.2),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCuratedSectionTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'Curated for You',
        style: GoogleFonts.newsreader(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark),
      ),
    );
  }

  Widget _buildCuratedCard(Map<String, String> article) {
    final url = article['url']!;
    final imageUrl = article['imageUrl'] ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        elevation: 0,
        shadowColor: Colors.black12,
        child: InkWell(
          onTap: () => _openUrl(url),
          borderRadius: BorderRadius.circular(32),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: imageUrl.isEmpty
                        ? ColoredBox(
                            color: _softBlush,
                            child: Icon(Icons.article_outlined, color: _primary.withValues(alpha: 0.6), size: 40),
                          )
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => ColoredBox(
                              color: _softBlush,
                              child: Icon(Icons.article_outlined, color: _primary.withValues(alpha: 0.6), size: 40),
                            ),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              final total = loadingProgress!.expectedTotalBytes;
                              final value = total != null && total > 0
                                  ? loadingProgress.cumulativeBytesLoaded / total
                                  : null;
                              return ColoredBox(
                                color: _softBlush,
                                child: Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _primary,
                                      value: value,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (article['tag'] ?? '').toUpperCase(),
                        style: GoogleFonts.newsreader(fontSize: 10, fontWeight: FontWeight.bold, color: _primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        article['title']!,
                        style: GoogleFonts.newsreader(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark, height: 1.2),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        article['description']!,
                        style: GoogleFonts.newsreader(fontSize: 12, color: _textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'Read Story',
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
  }
}
