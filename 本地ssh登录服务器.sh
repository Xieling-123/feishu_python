# 都需要把ssh的密匙下载下来，这个密匙是需要在关机状态下面和服务器绑定的，而且安全组需要加入端口让浏览器和本地端口能接入服务器，后续需要重新开机

# 情况 A：如果你在 WSL 终端（xl@localhost）
ssh -i ~/first_lianjie.pem ubuntu@121.4.104.205

# 情况 B：如果你在 Windows 的 Git Bash 里
ssh -i /c/Users/20503/Downloads/first_lianjie.pem ubuntu@121.4.104.205