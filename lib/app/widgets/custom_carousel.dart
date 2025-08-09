import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_carousel_widget/flutter_carousel_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/user_providers.dart';

class CustomCarousel extends ConsumerStatefulWidget {
  const CustomCarousel({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _CustomCarouselState();
}

class _CustomCarouselState extends ConsumerState<CustomCarousel> {
  @override
  Widget build(BuildContext context) {
    final c = ref.watch(currentCityProvider);
    final news = ref.watch(newsFutureProvider);
    if (c == null) {
      return Container();
    }
    return news.when(
      data: (data) {
        if (data.isEmpty) {
          return Container();
        }
        return Column(
          children: [
            FlutterCarousel(
              options: FlutterCarouselOptions(
                enlargeCenterPage: true,
                viewportFraction: .85,
                // height: 200,
                autoPlay: true,
                slideIndicator: CircularSlideIndicator(),
                enableInfiniteScroll: data.length > 1,
                aspectRatio: 2,
                showIndicator: true,
                floatingIndicator: true,
              ),
              items: data
                  .map(
                    (e) => ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: e.photoUrl,
                        fit: BoxFit.cover,
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const Gap(15),
          ],
        );
        // return FluttertCarousel
      },
      error: (error, s) => Container(),
      loading: () => Container(),
    );
  }
}
