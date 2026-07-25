import urllib.request
import re
req = urllib.request.Request("https://rapidapi.com/sdbqazse4/api/instagram-downloader-scraper-reels-igtv-posts-stories", headers={"User-Agent": "Mozilla/5.0"})
html = urllib.request.urlopen(req).read().decode("utf-8")
print(set(re.findall(r'"path":"(/[^"]+)"', html)))
