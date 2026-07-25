from flask import Flask, request, jsonify
import yt_dlp

app = Flask(__name__)

@app.route('/api/info', methods=['GET'])
def get_info():
    url = request.args.get('url')
    if not url:
        return jsonify({'error': 'URL is required'}), 400

    ydl_opts = {
        'quiet': True,
        'no_warnings': True,
        'format': 'best',
        'cookiesfrombrowser': ('edge',), # Try Edge instead to avoid Chrome DB locks
    }

    try:
        with yt_dlp.YoutubeDL(ydl_opts) as ydl:
            info = ydl.extract_info(url, download=False)
            
            # yt-dlp returns a dict. For instagram, it often gives 'url', 'thumbnail', 'title'
            return jsonify({
                'media_url': info.get('url'),
                'thumbnail': info.get('thumbnail'),
                'title': info.get('title') or info.get('description') or 'Instagram Media',
                'id': info.get('id', 'unknown'),
                'uploader': info.get('uploader') or info.get('channel') or '@instagram_user'
            })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    # Run on all interfaces so emulator can reach it via 10.0.2.2
    app.run(host='0.0.0.0', port=5000)
