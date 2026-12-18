part of '../setting_source_pages.dart';

class SourcePluginSettingsPage extends StatelessWidget {
  const SourcePluginSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final id = _s.s('source.pluginId', 'netease');
        final name = _pluginName(id);
        final enabled = _s.b('source.$id.enabled', true);
        return GlassListPage(
          title: name,
          children: (context, collapse) => [
            MeiGroup(
              children: [
                MeiRow(
                  title: '版本',
                  subtitle: '1.0.0',
                  showDisclosure: false,
                ),
                MeiRow(
                  title: '状态',
                  subtitle: enabled ? '已启用' : '已禁用',
                  showDisclosure: false,
                ),
                MeiRow(
                  title: '启用',
                  icon: SfSymbols.switch2,
                  trailing: GlassSwitch(
                    value: enabled,
                    onChanged: (v) => _s.set('source.$id.enabled', v),
                  ),
                  onTap: () => _s.set('source.$id.enabled', !enabled),
                  showDisclosure: false,
                ),
              ],
            ),
            if (id == 'netease')
              MeiGroup(
                title: '账号',
                children: [
                  MeiRow(
                    title: '扫码登录',
                    icon: SfSymbols.qrcode,
                    onTap: () => go(context, 'account/pc_qr_login'),
                  ),
                  MeiRow(
                    title: '网页登录',
                    icon: SfSymbols.globe,
                    onTap: () => go(context, 'account/web_login'),
                  ),
                  MeiRow(
                    title: '手机号登录',
                    icon: SfSymbols.phone,
                    onTap: () => go(context, 'account/login'),
                  ),
                ],
              ),
            MeiGroup(
              title: '插件配置',
              children: [
                if (id == 'netease')
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('网易云音乐为内置音源，无需填写参数。'),
                  )
                else
                  const MeiRow(
                    title: '此插件无需填写参数。',
                    showDisclosure: false,
                  ),
              ],
            ),
            MeiGroup(
              children: [
                MeiRow(
                  title: '从文件更新',
                  icon: SfSymbols.arrowDown,
                  onTap: () => showInfoDialog(context, title: '从文件更新', message: '请选择新的插件包文件。'),
                ),
                MeiRow(
                  title: '从链接更新',
                  icon: SfSymbols.link,
                  onTap: () => showInfoDialog(context, title: '从链接更新', message: '请检查 HTTPS 链接后重试。'),
                ),
                MeiActionRow(
                  title: '移除音源',
                  icon: SfSymbols.trash,
                  destructive: true,
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: '移除音源？',
                      message: '已保存的歌曲和下载文件会保留。',
                      confirm: '移除',
                      destructive: true,
                    );
                    if (ok && context.mounted) Navigator.of(context).maybePop();
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
