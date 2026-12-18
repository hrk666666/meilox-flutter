/// Route table mirroring MeiloX's `ui/screen/Screen.kt`.
///
/// Every entry maps 1:1 to a route in the original app, so the port
/// covers the same navigation surface. Section labels are copied
/// verbatim from MeiloX's `values-zh/strings.xml`.
library;

class AppRoute {
  const AppRoute(this.route, this.title, {this.sections = const []});
  final String route;
  final String title;

  /// Group headings shown by the generic section page.
  final List<List<String>> sections;
}

const appRoutes = <AppRoute>[
  AppRoute('home', '首页'),
  AppRoute('library', '媒体库'),
  AppRoute(
    'library_category',
    '媒体库分类',
    sections: [
      ["歌曲", "歌单", "专辑", "艺人"],
      ["历史", "播客", "云盘", "下载"],
    ],
  ),
  AppRoute('find_music', '发现'),
  AppRoute(
    'playlist_category',
    '歌单分类',
    sections: [
      ["全部歌单", "创建的歌单", "收藏的歌单"],
    ],
  ),
  AppRoute(
    'search_result',
    '搜索结果',
    sections: [
      ["歌曲", "专辑", "歌手", "歌单"],
    ],
  ),
  AppRoute(
    'playlist',
    '歌单',
    sections: [
      ["歌曲", "评论"],
    ],
  ),
  AppRoute('setting', '设置'),
  AppRoute('setting/content', '内容设置'),
  AppRoute(
    'account/login',
    '网易云登录',
    sections: [
      ["手机号登录"],
    ],
  ),
  AppRoute(
    'account/web_login',
    '网页登录',
    sections: [
      ["网页登录"],
    ],
  ),
  AppRoute(
    'account/pc_qr_login',
    '电脑扫码登录',
    sections: [
      ["扫码登录"],
    ],
  ),
  AppRoute(
    'account/home',
    '账号主页',
    sections: [
      ["账号信息"],
      ["退出登录"],
    ],
  ),
  AppRoute(
    'account/musician',
    '网易云音乐人',
    sections: [
      ["音乐人信息"],
    ],
  ),
  AppRoute(
    'account/security',
    '账号安全',
    sections: [
      ["绑定手机", "绑定邮箱"],
      ["设备管理", "登录记录"],
    ],
  ),
  AppRoute(
    'account/security/bindings',
    '账号绑定',
    sections: [
      ["手机号", "邮箱", "第三方账号"],
    ],
  ),
  AppRoute(
    'account/security/devices',
    '设备管理',
    sections: [
      ["当前设备", "其他设备"],
    ],
  ),
  AppRoute(
    'account/security/authorizations',
    '授权管理',
    sections: [
      ["已授权应用"],
    ],
  ),
  AppRoute(
    'account/security/web',
    '网页授权',
    sections: [
      ["网页登录授权"],
    ],
  ),
  AppRoute(
    'account/connections',
    '关联账号',
    sections: [
      ["已关联账号", "关联新账号"],
    ],
  ),
  AppRoute(
    'account/listening_rank',
    '听歌排行',
    sections: [
      ["本周", "本月", "所有时间"],
    ],
  ),
  AppRoute(
    'account/listening_stats',
    '听歌统计',
    sections: [
      ["听歌时长", "播放次数", "活跃天数"],
    ],
  ),
  AppRoute(
    'setting/appearance/liquid-glass',
    '液态玻璃',
    sections: [
      ["渲染精度", "节拍灵敏度", "网格细分"],
      ["背景动画", "随播放流动", "始终流动", "静态"],
      ["流动速度"],
    ],
  ),
  AppRoute(
    'setting/appearance',
    '外观',
    sections: [
      ["主题", "界面字间距", "底部悬浮内容额外抬高", "多彩页面背景", "主题色"],
      ["歌单", "歌单封面样式", "歌单封面", "第一首歌曲封面", "组合图片"],
      ["播放器", "播放页保持屏幕常亮", "加载原图封面", "进度条样式", "动态波浪", "直线"],
    ],
  ),
  AppRoute(
    'setting/general',
    '通用',
    sections: [
      ["启动与导航", "启动时继续上次页面", "默认启动页面"],
      ["网易云音乐链接", "默认打开链接", "识别剪贴板链接"],
      ["复制登录会话"],
    ],
  ),
  AppRoute(
    'setting/general/local-mcp',
    '本地 MCP',
    sections: [
      ["识别剪贴板链接"],
    ],
  ),
  AppRoute(
    'setting/lyrics',
    '歌词',
    sections: [
      ["悬浮窗歌词", "显示翻译", "显示下一句", "歌词大小"],
      ["歌词字体", "主歌词字重", "主歌词大小", "翻译歌词字重", "翻译歌词大小"],
    ],
  ),
  AppRoute(
    'setting/play',
    '播放',
    sections: [
      ["均衡器"],
      ["进度条样式", "动态波浪", "直线"],
      ["无缝播放"],
    ],
  ),
  AppRoute(
    'setting/equalizer',
    '均衡器',
    sections: [
      ["启用均衡器", "预设", "前级增益", "重置", "平直", "原声"],
    ],
  ),
  AppRoute(
    'setting/download',
    '下载',
    sections: [
      ["下载目录"],
      ["确认下载", "当前音质", "修改设置", "查看队列", "开始下载"],
    ],
  ),
  AppRoute(
    'setting/storage',
    '存储管理',
    sections: [
      ["缓存", "数据库"],
      ["清理"],
    ],
  ),
  AppRoute(
    'setting/sources',
    '音源管理',
    sections: [
      ["音源清单", "默认浏览源", "默认搜索源"],
      ["启动时自动切换播放音源", "自动切换播放音源"],
    ],
  ),
  AppRoute(
    'setting/sources/market',
    '音源市场',
    sections: [
      ["插件市场"],
      ["已安装"],
    ],
  ),
  AppRoute(
    'setting/sources/plugin',
    '音源插件',
    sections: [
      ["权限", "存储"],
    ],
  ),
  AppRoute(
    'source/content',
    '音源内容',
    sections: [
      ["内容", "收藏", "历史"],
    ],
  ),
  AppRoute(
    'source/artist/songs',
    '歌手歌曲',
    sections: [
      ["歌曲", "专辑", "合集"],
    ],
  ),
  AppRoute(
    'source/artist/albums',
    '歌手专辑',
    sections: [
      ["专辑", "歌曲"],
    ],
  ),
  AppRoute(
    'source/account',
    '音源账号',
    sections: [
      ["账号信息"],
      ["退出登录"],
    ],
  ),
  AppRoute(
    'source/playlist/create',
    '创建歌单',
    sections: [
      ["输入歌单名称", "设置为隐私歌单", "仅自己可见", "所有人可见"],
      ["创建"],
    ],
  ),
  AppRoute(
    'source/playlist/edit',
    '编辑歌单',
    sections: [
      ["输入歌单名称"],
      ["删除"],
    ],
  ),
  AppRoute(
    'source/playlist/picker',
    '选择歌单',
    sections: [
      ["选择歌单", "新建歌单"],
    ],
  ),
  AppRoute(
    'download_manage',
    '下载管理',
    sections: [
      ["当前音质", "修改设置", "查看队列", "开始下载"],
    ],
  ),
  AppRoute(
    'local_music',
    '本地音乐',
    sections: [
      ["歌曲", "专辑", "艺人"],
      ["文件夹"],
    ],
  ),
  AppRoute(
    'local_songs',
    '本地歌曲',
    sections: [
      ["全部", "最近添加", "最近播放"],
    ],
  ),
  AppRoute(
    'everyday',
    '每日推荐',
    sections: [
      ["每日推荐"],
    ],
  ),
  AppRoute(
    'album',
    '专辑',
    sections: [
      ["歌曲", "评论", "简介"],
    ],
  ),
  AppRoute(
    'artist',
    '歌手',
    sections: [
      ["热门单曲", "专辑", "歌手信息"],
      ["关注", "已关注"],
    ],
  ),
  AppRoute(
    'artist-info',
    '歌手信息',
    sections: [
      ["简介", "作品", "单曲", "专辑", "MV"],
      ["歌手身份", "创作领域", "译名", "别名"],
    ],
  ),
  AppRoute(
    'artist-songs',
    '歌手歌曲',
    sections: [
      ["热门单曲", "播放热门单曲"],
    ],
  ),
  AppRoute(
    'artist-albums',
    '歌手专辑',
    sections: [
      ["专辑"],
      ["歌手信息"],
    ],
  ),
  AppRoute(
    'history',
    '播放历史',
    sections: [
      ["历史记录"],
    ],
  ),
  AppRoute(
    'podcasts',
    '播客',
    sections: [
      ["为你推荐", "分类播客", "精选播客", "发现"],
      ["我的订阅", "我的播客"],
    ],
  ),
  AppRoute(
    'podcast',
    '播客详情',
    sections: [
      ["订阅", "已订阅"],
    ],
  ),
  AppRoute(
    'cloud_music',
    '云盘',
    sections: [
      ["云盘里还没有歌曲"],
    ],
  ),
  AppRoute(
    'search',
    '搜索',
    sections: [
      ["搜索", "清除搜索"],
      ["搜索歌曲、专辑、艺人、歌单与播客"],
    ],
  ),
  AppRoute(
    'private_messages',
    '私信',
    sections: [
      ["私信"],
      ["搜索关注的人"],
    ],
  ),
  AppRoute(
    'official_messages',
    '官方消息',
    sections: [
      ["官方号消息"],
    ],
  ),
  AppRoute(
    'private_message',
    '会话',
    sections: [
      ["私信"],
    ],
  ),
  AppRoute(
    'message_contacts',
    '联系人',
    sections: [
      ["联系人"],
    ],
  ),
  AppRoute(
    'listen_together',
    '一起听',
    sections: [
      ["创建房间", "加入房间", "结束房间"],
      ["邀请朋友", "粘贴邀请"],
    ],
  ),
  AppRoute(
    'song_recognition',
    '识曲',
    sections: [
      ["听歌识曲", "识别剪贴板链接"],
    ],
  ),
  AppRoute(
    'comment',
    '评论',
    sections: [
      ["热门", "最新"],
    ],
  ),
  AppRoute(
    'song_wiki',
    '歌曲百科',
    sections: [
      ["回忆坐标", "歌曲标签", "基础信息", "关联资料", "精选乐评"],
      ["相似歌曲", "相关歌单"],
      ["第一次听", "累计播放"],
    ],
  ),
  AppRoute(
    'test',
    '测试',
    sections: [
      ["测试"],
    ],
  ),
  AppRoute(
    'about',
    '关于',
    sections: [
      ["版本", "开源许可", "更新日志"],
    ],
  ),
  AppRoute(
    'log',
    '日志',
    sections: [
      ["运行日志"],
    ],
  ),
  AppRoute(
    'player',
    '正在播放',
    sections: [
      ["歌词"],
    ],
  ),
];

AppRoute? routeByName(String name) {
  for (final r in appRoutes) {
    if (r.route == name) return r;
  }
  return null;
}
