from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
import pymysql
from datetime import datetime
import os
from datetime import datetime
from werkzeug.utils import secure_filename
import config

app = Flask(__name__)
CORS(app)
app.config.from_object(config.Config)

# Database connection
def get_db_connection():
    return pymysql.connect(
        host=config.Config.MYSQL_HOST,
        user=config.Config.MYSQL_USER,
        password=config.Config.MYSQL_PASSWORD,
        database=config.Config.MYSQL_DB,
        cursorclass=pymysql.cursors.DictCursor
    )

# Create upload folder if not exists
if not os.path.exists(config.Config.UPLOAD_FOLDER):
    os.makedirs(config.Config.UPLOAD_FOLDER)

def allowed_file(filename):
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in config.Config.ALLOWED_EXTENSIONS

# Routes
@app.route('/api/login', methods=['POST'])
def login():
    data = request.json
    username = data.get('username')
    password = data.get('password')
    
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            sql = "SELECT * FROM admin WHERE username = %s AND password = %s"
            cursor.execute(sql, (username, password))
            admin = cursor.fetchone()
            
            if admin:
                return jsonify({
                    'success': True,
                    'message': 'Login berhasil',
                    'admin': admin
                })
            else:
                return jsonify({
                    'success': False,
                    'message': 'Username atau password salah'
                }), 401
    finally:
        connection.close()

# Alat/Ruangan CRUD
def convert_item(item):
    # Misal untuk alat_ruangan
    if 'created_at' in item and item['created_at']:
        item['created_at'] = item['created_at'].isoformat()
    if 'updated_at' in item and item['updated_at']:
        item['updated_at'] = item['updated_at'].isoformat()
    return item

def convert_datetime_to_iso(item, fields=None):
    for key in fields or []:
        value = item.get(key)
        if not value:
            continue
        if isinstance(value, datetime):
            item[key] = value.isoformat()
        elif isinstance(value, str):
            try:
                # Coba parse format MySQL datetime biasa (yyyy-mm-dd hh:mm:ss)
                dt = datetime.strptime(value, "%Y-%m-%d %H:%M:%S")
                item[key] = dt.isoformat()
            except ValueError:
                # Kalau string GMT, parse format GMT
                try:
                    dt = datetime.strptime(value, "%a, %d %b %Y %H:%M:%S GMT")
                    item[key] = dt.isoformat()
                except ValueError:
                    pass
    return item

@app.route('/api/alat-ruangan', methods=['GET'])
def get_alat_ruangan():
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT * FROM alat_ruangan ORDER BY created_at DESC")
            items = cursor.fetchall()
            items = [convert_datetime_to_iso(i, ['tanggal_booking', 'tanggal_checkout', 'created_at']) for i in items]
            return jsonify({'success': True, 'data': items})

    finally:
        connection.close()

@app.route('/api/alat-ruangan/<int:id>', methods=['GET'])
def get_alat_ruangan_by_id(id):
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT * FROM alat_ruangan WHERE id = %s", (id,))
            item = cursor.fetchone()
            return jsonify({'success': True, 'data': item})
    finally:
        connection.close()

@app.route('/api/alat-ruangan', methods=['POST'])
def create_alat_ruangan():
    data = request.form
    nama = data.get('nama')
    jenis = data.get('jenis')
    
    # Handle file upload
    foto_path = None
    if 'foto' in request.files:
        file = request.files['foto']
        if file and allowed_file(file.filename):
            filename = secure_filename(f"{datetime.now().timestamp()}_{file.filename}")
            file.save(os.path.join(config.Config.UPLOAD_FOLDER, filename))
            foto_path = filename
    
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            sql = "INSERT INTO alat_ruangan (nama, jenis, foto_path) VALUES (%s, %s, %s)"
            cursor.execute(sql, (nama, jenis, foto_path))
            connection.commit()
            return jsonify({'success': True, 'message': 'Data berhasil ditambahkan'})
    finally:
        connection.close()

@app.route('/api/alat-ruangan/<int:id>', methods=['PUT'])
def update_alat_ruangan(id):
    data = request.form
    nama = data.get('nama')
    jenis = data.get('jenis')
    
    # Handle file upload
    foto_path = None
    if 'foto' in request.files:
        file = request.files['foto']
        if file and allowed_file(file.filename):
            filename = secure_filename(f"{datetime.now().timestamp()}_{file.filename}")
            file.save(os.path.join(config.Config.UPLOAD_FOLDER, filename))
            foto_path = filename
    
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            if foto_path:
                sql = "UPDATE alat_ruangan SET nama = %s, jenis = %s, foto_path = %s WHERE id = %s"
                cursor.execute(sql, (nama, jenis, foto_path, id))
            else:
                sql = "UPDATE alat_ruangan SET nama = %s, jenis = %s WHERE id = %s"
                cursor.execute(sql, (nama, jenis, id))
            connection.commit()
            return jsonify({'success': True, 'message': 'Data berhasil diperbarui'})
    finally:
        connection.close()

@app.route('/api/alat-ruangan/<int:id>', methods=['DELETE'])
def delete_alat_ruangan(id):
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute("DELETE FROM alat_ruangan WHERE id = %s", (id,))
            connection.commit()
            return jsonify({'success': True, 'message': 'Data berhasil dihapus'})
    finally:
        connection.close()

# Peminjam CRUD
@app.route('/api/peminjam', methods=['GET'])
def get_peminjam():
    search = request.args.get('search', '')
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            if search:
                sql = """
                    SELECT 
                        p.id, p.nama, p.domisili,
                        DATE_FORMAT(p.tanggal_booking, '%Y-%m-%d') as tanggal_booking,
                        DATE_FORMAT(p.tanggal_checkout, '%Y-%m-%d') as tanggal_checkout,
                        p.foto_ktp_path, p.alat_ruangan_id, p.status,
                        DATE_FORMAT(p.created_at, '%Y-%m-%dT%H:%i:%s') as created_at,
                        ar.nama as alat_ruangan_nama
                    FROM peminjam p
                    LEFT JOIN alat_ruangan ar ON p.alat_ruangan_id = ar.id
                    WHERE p.nama LIKE %s
                    ORDER BY p.created_at DESC
                """
                cursor.execute(sql, (f'%{search}%',))
            else:
                sql = """
                    SELECT 
                        p.id, p.nama, p.domisili,
                        DATE_FORMAT(p.tanggal_booking, '%Y-%m-%d') as tanggal_booking,
                        DATE_FORMAT(p.tanggal_checkout, '%Y-%m-%d') as tanggal_checkout,
                        p.foto_ktp_path, p.alat_ruangan_id, p.status,
                        DATE_FORMAT(p.created_at, '%Y-%m-%dT%H:%i:%s') as created_at,
                        ar.nama as alat_ruangan_nama
                    FROM peminjam p
                    LEFT JOIN alat_ruangan ar ON p.alat_ruangan_id = ar.id
                    ORDER BY p.created_at DESC
                """
                cursor.execute(sql)

            items = cursor.fetchall()
            return jsonify({'success': True, 'data': items})
    finally:
        connection.close()

@app.route('/api/peminjam/<int:id>', methods=['GET'])
def get_peminjam_by_id(id):
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT * FROM peminjam WHERE id = %s", (id,))
            item = cursor.fetchone()
            return jsonify({'success': True, 'data': item})
    finally:
        connection.close()

@app.route('/api/peminjam', methods=['POST'])
def create_peminjam():
    data = request.form
    nama = data.get('nama')
    domisili = data.get('domisili')
    tanggal_booking = data.get('tanggal_booking')
    tanggal_checkout = data.get('tanggal_checkout')
    alat_ruangan_id = data.get('alat_ruangan_id')
    
    # Handle file upload
    foto_ktp_path = None
    if 'foto_ktp' in request.files:
        file = request.files['foto_ktp']
        if file and allowed_file(file.filename):
            filename = secure_filename(f"{datetime.now().timestamp()}_{file.filename}")
            file.save(os.path.join(config.Config.UPLOAD_FOLDER, filename))
            foto_ktp_path = filename
    
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            sql = """
                INSERT INTO peminjam 
                (nama, domisili, tanggal_booking, tanggal_checkout, foto_ktp_path, alat_ruangan_id) 
                VALUES (%s, %s, %s, %s, %s, %s)
            """
            cursor.execute(sql, (nama, domisili, tanggal_booking, tanggal_checkout, foto_ktp_path, alat_ruangan_id))
            connection.commit()
            return jsonify({'success': True, 'message': 'Peminjam berhasil ditambahkan'})
    finally:
        connection.close()

@app.route('/api/peminjam/<int:id>', methods=['PUT'])
def update_peminjam(id):
    data = request.form
    nama = data.get('nama')
    domisili = data.get('domisili')
    tanggal_booking = data.get('tanggal_booking')
    tanggal_checkout = data.get('tanggal_checkout')
    alat_ruangan_id = data.get('alat_ruangan_id')
    status = data.get('status')
    
    # Handle file upload
    foto_ktp_path = None
    if 'foto_ktp' in request.files:
        file = request.files['foto_ktp']
        if file and allowed_file(file.filename):
            filename = secure_filename(f"{datetime.now().timestamp()}_{file.filename}")
            file.save(os.path.join(config.Config.UPLOAD_FOLDER, filename))
            foto_ktp_path = filename
    
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            if foto_ktp_path:
                sql = """
                    UPDATE peminjam 
                    SET nama = %s, domisili = %s, tanggal_booking = %s, 
                        tanggal_checkout = %s, foto_ktp_path = %s, alat_ruangan_id = %s, status = %s
                    WHERE id = %s
                """
                cursor.execute(sql, (nama, domisili, tanggal_booking, tanggal_checkout, 
                                   foto_ktp_path, alat_ruangan_id, status, id))
            else:
                sql = """
                    UPDATE peminjam 
                    SET nama = %s, domisili = %s, tanggal_booking = %s, 
                        tanggal_checkout = %s, alat_ruangan_id = %s, status = %s
                    WHERE id = %s
                """
                cursor.execute(sql, (nama, domisili, tanggal_booking, tanggal_checkout, 
                                   alat_ruangan_id, status, id))
            connection.commit()
            return jsonify({'success': True, 'message': 'Peminjam berhasil diperbarui'})
    finally:
        connection.close()

@app.route('/api/peminjam/<int:id>', methods=['DELETE'])
def delete_peminjam(id):
    connection = get_db_connection()
    try:
        with connection.cursor() as cursor:
            cursor.execute("DELETE FROM peminjam WHERE id = %s", (id,))
            connection.commit()
            return jsonify({'success': True, 'message': 'Peminjam berhasil dihapus'})
    finally:
        connection.close()

# Serve uploaded files
@app.route('/uploads/<filename>')
def uploaded_file(filename):
    return send_from_directory(config.Config.UPLOAD_FOLDER, filename)

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)