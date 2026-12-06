#!/bin/sh
# Fresh yt-dlp at each start (then updated daily, or on extraction errors, by ydl)
pip install --quiet --upgrade "yt-dlp[default]" || echo "yt-dlp update failed, using the installed version"
exec python3 /opt/ydl/ydl
