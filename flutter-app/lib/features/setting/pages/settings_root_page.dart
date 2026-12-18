part of '../setting_pages.dart';

class SettingsRootPage extends StatelessWidget {
  const SettingsRootPage({super.key, this.tabIndex = 0, this.onTabSelected});

  final int tabIndex;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    final wide = deviceInfoOf(context).usesWideLayout;
    return CollapsingGlassPage(
      title: '设置',
      showsLargeTitle: !wide,
      showBack: false,
      background: ColoredBox(color: T.bgOf(context)),
      bottomBar: buildRootTabBar(
        context,
        index: tabIndex,
        onSelected: onTabSelected ?? (_) {},
        accessory: MiniPlayer(
          track: currentTrack.value,
          onTap: () => openPlayer(context),
        ),
      ),
      bodyBuilder: (context, controller, collapse) {
        final top =
            MediaQuery.paddingOf(context).top + (wide ? T.toolbarH : 44);
        return ListView(
          controller: controller,
          padding: EdgeInsets.only(
            top: top,
            bottom: bottomChromeReservation(context) +
                MediaQuery.paddingOf(context).bottom +
                8,
          ),
          children: [
            if (!wide) FadingLargeTitle(text: '设置', collapse: collapse),
            const SizedBox(height: 4),
            // Reference 03-settings: a pill search field sits right below the
            // large title, above the account group.
            SearchField(
              hint: '搜索设置',
              onTap: () => go(context, 'search'),
            ),
            const SizedBox(height: 8),
            MeiGroup(
              title: '账号',
              children: [
                MeiRow(
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFB8D4F0), Color(0xFF6A8FC8)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const SfIcon(
                      SfSymbols.personFill,
                      color: Color(0xFFFFFFFF),
                      size: 22,
                    ),
                  ),
                  title: '网易云账号',
                  subtitle: '未登录 · 点击登录',
                  onTap: () => go(context, 'account/login'),
                ),
                MeiRow(
                  title: '音乐服务',
                  icon: SfSymbols.musicNote,
                  onTap: () => go(context, 'setting/source'),
                ),
              ],
            ),
            MeiGroup(
              title: '应用',
              children: [
                MeiRow(
                  title: '通用',
                  icon: SfSymbols.gear,
                  onTap: () => go(context, 'setting/general'),
                ),
                MeiRow(
                  title: '外观',
                  icon: SfSymbols.paintbrush,
                  onTap: () => go(context, 'setting/appearance'),
                ),
                MeiRow(
                  title: '内容',
                  icon: SfSymbols.rectangleGrid1x2,
                  onTap: () => go(context, 'setting/content'),
                ),
                MeiRow(
                  title: '播放',
                  icon: SfSymbols.waveform,
                  onTap: () => go(context, 'setting/play'),
                ),
                MeiRow(
                  title: '歌词',
                  icon: SfSymbols.quoteBubbleFill,
                  onTap: () => go(context, 'setting/lyrics'),
                ),
                MeiRow(
                  title: '下载',
                  icon: SfSymbols.arrowDownCircleFill,
                  onTap: () => go(context, 'setting/download'),
                ),
                MeiRow(
                  title: '存储管理',
                  icon: SfSymbols.folder,
                  onTap: () => go(context, 'setting/storage'),
                ),
              ],
            ),
            MeiGroup(
              title: '扩展',
              children: [
                MeiRow(
                  title: '私信',
                  icon: SfSymbols.bubbleLeftAndBubbleRight,
                  onTap: () => go(context, 'private_messages'),
                ),
                MeiRow(
                  title: '一起听',
                  icon: SfSymbols.person2Badge,
                  onTap: () => go(context, 'listen_together'),
                ),
                MeiRow(
                  title: '听歌识曲',
                  icon: SfSymbols.waveform,
                  onTap: () => go(context, 'song_recognition'),
                ),
              ],
            ),
            MeiGroup(
              title: '信息',
              children: [
                MeiRow(
                  title: '关于',
                  icon: SfSymbols.infoCircle,
                  onTap: () => go(context, 'about'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// setting/content — 内容设置
// ---------------------------------------------------------------------------
