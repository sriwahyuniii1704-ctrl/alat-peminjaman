import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    # Database configuration
    MYSQL_HOST = 'localhost'
    MYSQL_USER = 'root'  # Ganti dengan username MySQL Anda
    MYSQL_PASSWORD = ''  # Ganti dengan password MySQL Anda
    MYSQL_DB = 'peminjaman_sekolah'
    MYSQL_CURSORCLASS = 'DictCursor'
    
    # Upload configuration
    UPLOAD_FOLDER = 'uploads'
    ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif'}
    MAX_CONTENT_LENGTH = 16 * 1024 * 1024  # 16MB max file size