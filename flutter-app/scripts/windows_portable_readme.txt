MeiloX Windows x64 绿色版

运行：解压后双击 meilox.exe（无需安装，无需管理员权限）。
目录结构不可改动：meilox.exe 必须与 flutter_windows.dll、data\、mpv\ 同级。
系统要求：Windows 10/11 x64，带 OpenGL/D3D11 显卡驱动。
首次启动需联网获取歌单/封面（与 Linux 版同一套网易云接口）。

音频播放：由随包的 mpv\mpv.exe 作为播放内核真实解码输出（默认 WASAPI），
mpv 目录不可删除；若被安全软件拦截，可将 mpv 目录加入白名单。
歌词：逐字歌词来自网易云 yrc（studio 接口 /api/song/lyric/v1），逐字扫亮。
