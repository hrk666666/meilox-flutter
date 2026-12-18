part of '../setting_pages.dart';

class GeneralSettingsPage extends StatelessWidget {
  const GeneralSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '通用',
        children: (context, collapse) => [
          MeiGroup(
            title: '应用',
            children: [
              MeiRow(
                title: '音源管理',
                icon: SfSymbols.musicNoteList,
                onTap: () => go(context, 'setting/sources'),
              ),
              MeiRow(
                title: '本地 MCP 服务',
                icon: SfSymbols.link,
                onTap: () => go(context, 'setting/general/local-mcp'),
              ),
              MeiRow(
                title: '网易云音乐链接',
                icon: SfSymbols.link,
                onTap: () => showInfoDialog(
                  context,
                  title: '网易云音乐链接',
                  message: '默认打开链接：在浏览器中打开 music.163.com 链接。\n无法打开系统链接设置。',
                ),
              ),
              MeiToggle(
                title: '识别剪贴板链接',
                description: '启动时读取一次剪贴板，打开链接前会先询问。',
                icon: SfSymbols.documentOnClipboard,
                value: _s.b('general.recognizeClipboard', true),
                onChanged: (v) => _s.set('general.recognizeClipboard', v),
              ),
            ],
          ),
          MeiGroup(
            title: '账号',
            children: [
              MeiRow(
                title: '复制登录会话',
                icon: SfSymbols.documentOnDocument,
                onTap: () => showInfoDialog(
                  context,
                  title: '复制登录会话',
                  message: '当前未登录，没有可复制的登录会话。',
                ),
              ),
              MeiActionRow(
                title: '退出登录',
                icon: SfSymbols.rectanglePortraitAndArrowRight,
                destructive: true,
                onTap: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: '退出登录',
                    message: '确定退出本应用中的当前账号吗？退出后需重新登录才能使用账号相关功能。',
                    confirm: '确认退出',
                  );
                  if (ok && context.mounted) {
                    showInfoDialog(
                      context,
                      title: '退出登录',
                      message: '当前没有登录的账号。',
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
