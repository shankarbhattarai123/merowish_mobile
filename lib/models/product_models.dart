class BannerModel {
  final String id;
  final String title;
  final String subtitle;
  final String buttonText;
  final String imageUrl;
  final String? link;

  BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.imageUrl,
    this.link,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    String imageUrl = json['image_url'] ?? '';
    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = 'https://merowish.com.np$imageUrl';
    }
    return BannerModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? json['highlight_text'] ?? '',
      buttonText: json['button_label'] ?? json['button_text'] ?? 'Learn More',
      imageUrl: imageUrl,
      link: json['link'],
    );
  }
}

class FestiveOfferCardModel {
  final String name;
  final String link;
  final String image;

  FestiveOfferCardModel({
    required this.name,
    required this.link,
    required this.image,
  });

  factory FestiveOfferCardModel.fromJson(Map<String, dynamic> json) {
    String imageUrl = json['image'] ?? '';
    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = 'https://merowish.com.np$imageUrl';
    }
    return FestiveOfferCardModel(
      name: json['name'] ?? '',
      link: json['link'] ?? '',
      image: imageUrl,
    );
  }
}

class FestiveOfferModel {
  final bool enabled;
  final String title;
  final String backgroundLottieUrl;
  final String leftLottieUrl;
  final String rightLottieUrl;
  final String exploreLabel;
  final String exploreLink;
  final List<FestiveOfferCardModel> cards;

  FestiveOfferModel({
    required this.enabled,
    required this.title,
    required this.backgroundLottieUrl,
    required this.leftLottieUrl,
    required this.rightLottieUrl,
    required this.exploreLabel,
    required this.exploreLink,
    required this.cards,
  });

  factory FestiveOfferModel.fromJson(Map<String, dynamic> json) {
    final list = json['cards'] as List? ?? [];
    return FestiveOfferModel(
      enabled: json['enabled'] ?? false,
      title: json['title'] ?? '',
      backgroundLottieUrl:
          json['background_lottie_url'] ??
          json['background_lotte_url'] ??
          json['background_lottie'] ??
          json['background_lotte'] ??
          '',
      leftLottieUrl:
          json['left_lottie_url'] ??
          json['left_lotte_url'] ??
          json['left_lottie'] ??
          json['left_lotte'] ??
          '',
      rightLottieUrl:
          json['right_lottie_url'] ??
          json['right_lotte_url'] ??
          json['right_lottie'] ??
          json['right_lotte'] ??
          '',
      exploreLabel: json['explore_label'] ?? '',
      exploreLink: json['explore_link'] ?? '',
      cards: list.map((e) => FestiveOfferCardModel.fromJson(e)).toList(),
    );
  }
}

class StoreModel {
  final String id;
  final String name;
  final String logoUrl;
  final String? website;

  StoreModel({
    required this.id,
    required this.name,
    required this.logoUrl,
    this.website,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) {
    String name = json['title'] ?? json['name'] ?? '';
    String logoUrl = json['image_url'] ?? json['logo_url'] ?? '';

    if (logoUrl.isNotEmpty && !logoUrl.startsWith('http')) {
      logoUrl = 'https://merowish.com.np$logoUrl';
    }

    // Fallback for Nike if logo is missing or "no_image"
    if (name.toLowerCase().contains('nike') &&
        (logoUrl.isEmpty || logoUrl.contains('no_image.png'))) {
      logoUrl =
          'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a6/Logo_NIKE.svg/1200px-Logo_NIKE.svg.png';
    }

    return StoreModel(
      id: (json['id'] ?? '').toString(),
      name: name,
      logoUrl: logoUrl,
      website: json['link'] ?? json['website'] ?? '',
    );
  }
}

class ProductModel {
  final String id;
  final String name;
  final String store;
  final double price;
  final double oldPrice;
  final String imageUrl;
  final String? website;

  ProductModel({
    required this.id,
    required this.name,
    required this.store,
    required this.price,
    required this.oldPrice,
    required this.imageUrl,
    this.website,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    String imageUrl = json['image_url'] ?? '';
    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = 'https://merowish.com.np$imageUrl';
    }

    double currentPrice = 0.0;
    double originalPrice = 0.0;

    if (json['offer_price'] != null) {
      currentPrice = (json['offer_price'] as num).toDouble();
      final tempPrice = (json['price'] as num?)?.toDouble() ?? 0.0;
      if (tempPrice > currentPrice) {
        originalPrice = tempPrice;
      } else {
        originalPrice = (json['old_price'] as num?)?.toDouble() ?? 0.0;
      }
    } else {
      currentPrice = (json['price'] ?? 0).toDouble();
      originalPrice = (json['old_price'] ?? 0).toDouble();
    }

    return ProductModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      store: json['store'] ?? json['source_name'] ?? '',
      price: currentPrice,
      oldPrice: originalPrice,
      imageUrl: imageUrl,
      website: json['link'] ?? json['website'] ?? '',
    );
  }
}
