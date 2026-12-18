part of '../social_pages.dart';

class TestPage extends StatelessWidget {
  const TestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '测试',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: SizedBox(
            height: 200,
            child: MeiCard(
              padding: EdgeInsets.zero,
              child: Artwork(
                palette: currentTrack.value.palette,
                glyph: '',
                imageUrl: currentTrack.value.artworkUrl,
              ),
            ),
          ),
        ),
        const MeiGroup(
          children: [
            MeiRow(title: '组件预览', subtitle: '液态玻璃渲染检查页', showDisclosure: false),
          ],
        ),
      ],
    );
  }
}
