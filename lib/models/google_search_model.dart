class GoogleSearchResult {
  final String title;
  final String link;
  final String snippet;
  final String? imageUrl;
  final String displayLink;

  GoogleSearchResult({
    required this.title,
    required this.link,
    required this.snippet,
    this.imageUrl,
    required this.displayLink,
  });

  factory GoogleSearchResult.fromJson(Map<String, dynamic> json) {
    String? img;
    try {
      final pagemap = json['pagemap'] as Map<String, dynamic>?;
      if (pagemap != null) {
        final cseImage = pagemap['cse_image'] as List?;
        if (cseImage != null && cseImage.isNotEmpty) {
          img = cseImage[0]['src'];
        }
      }
    } catch (e) {
      // Ignore
    }

    return GoogleSearchResult(
      title: json['title'] ?? '',
      link: json['link'] ?? '',
      snippet: json['snippet'] ?? '',
      imageUrl: img,
      displayLink: json['displayLink'] ?? '',
    );
  }
}