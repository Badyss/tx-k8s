import os
import socket
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

def check_db():
    host = os.getenv("DB_HOST", "app-db")
    port = int(os.getenv("DB_PORT", "5432"))
    try:
        with socket.create_connection((host, port), timeout=1):
            return f"Connectée ({host}:{port})"
    except Exception as e:
        return f"Injoignable ({e})"

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/stress":
            end = time.time() + 0.5
            while time.time() < end:
                _ = 99999 * 99999

        pod = os.getenv("HOSTNAME", "inconnu")
        db_status = check_db()

        html = f"""<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <title>Plateforme Expérimentale K8s</title>
  <style>
    body {{ font-family: system-ui, sans-serif; max-width: 680px; margin: 40px auto; padding: 0 20px; line-height: 1.5; color: #1f2937; }}
    .card {{ background: #f3f4f6; padding: 16px; border-radius: 8px; margin-bottom: 20px; }}
    code, pre {{ background: #111827; color: #f9fafb; padding: 2px 6px; border-radius: 4px; font-size: 0.9em; }}
    pre {{ padding: 12px; overflow-x: auto; }}
    a.btn {{ display: inline-block; background: #2563eb; color: #fff; padding: 8px 14px; border-radius: 6px; text-decoration: none; }}
  </style>
</head>
<body>
  <h2>Cluster k3d opérationnel (Image de base)</h2>
  <div class="card">
    <strong>Pod actif :</strong> <code>{pod}</code><br>
    <strong>Base de données :</strong> <code>{db_status}</code>
  </div>

  <h3>Remplacer par ton application locale</h3>
  <ol>
    <li>Remplace le contenu du dossier <code>./app/</code> par ton code source et ton propre <code>Dockerfile</code>.</li>
    <li>Vérifie dans <code>config.env</code> que <code>BUILD_LOCAL="true"</code> et ajuste <code>APP_PORT</code> si nécessaire.</li>
    <li>Exécute le déploiement :
      <pre>./update.sh</pre>
      <em>(Ou fais simplement un <code>git commit</code> si le hook post-commit est activé.)</em>
    </li>
  </ol>
  <p><strong>Option image déjà compilée :</strong> passe <code>BUILD_LOCAL="false"</code> et <code>APP_IMAGE="ton-image:tag"</code> dans <code>config.env</code>, puis lance <code>./update.sh</code>.</p>

  <a class="btn" href="/stress">Simuler charge CPU (500 ms)</a>
</body>
</html>"""

        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(html.encode("utf-8"))

if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 80), Handler).serve_forever()
