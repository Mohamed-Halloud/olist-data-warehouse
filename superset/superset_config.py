import os

SECRET_KEY = os.environ.get("SUPERSET_SECRET_KEY")


# Keep the UI simple for a local setup
WTF_CSRF_ENABLED = True
ROW_LIMIT = 50000
SUPERSET_WEBSERVER_TIMEOUT = 120
