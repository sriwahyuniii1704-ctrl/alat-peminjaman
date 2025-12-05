import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import '../models/peminjam.dart';
import '../models/alat_ruangan.dart';

class CrudPeminjamDialog extends StatefulWidget {
  final Peminjam? peminjam;
  final List<AlatRuangan> alatRuanganList;
  final Function onSuccess;

  const CrudPeminjamDialog({
    Key? key,
    this.peminjam,
    required this.alatRuanganList,
    required this.onSuccess,
  }) : super(key: key);

  @override
  _CrudPeminjamDialogState createState() => _CrudPeminjamDialogState();
}

class _CrudPeminjamDialogState extends State<CrudPeminjamDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _domisiliController = TextEditingController();
  DateTime? _tanggalBooking;
  DateTime? _tanggalCheckout;
  String? _selectedAlatRuanganId;
  String? _selectedStatus;
  File? _selectedImage;
  bool _isLoading = false;
  Uint8List? _webImage; // khusus web

  @override
  void initState() {
    super.initState();
    if (widget.peminjam != null) {
      _namaController.text = widget.peminjam!.nama;
      _domisiliController.text = widget.peminjam!.domisili;
      _tanggalBooking = widget.peminjam!.tanggalBooking;
      _tanggalCheckout = widget.peminjam!.tanggalCheckout;
      _selectedAlatRuanganId = widget.peminjam!.alatRuanganId?.toString();
      _selectedStatus = widget.peminjam!.status;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _webImage = bytes;
          _selectedImage = null;
        });
      } else {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _webImage = null;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context, bool isBooking) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isBooking
          ? _tanggalBooking ?? DateTime.now()
          : _tanggalCheckout ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isBooking) {
          _tanggalBooking = picked;
        } else {
          _tanggalCheckout = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate() &&
        _tanggalBooking != null &&
        _tanggalCheckout != null) {
      if (_tanggalCheckout!.isBefore(_tanggalBooking!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tanggal checkout harus setelah tanggal booking'),
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        var url = Uri.parse('http://localhost:5000/api/peminjam');
        var request = http.MultipartRequest(
          widget.peminjam == null ? 'POST' : 'PUT',
          widget.peminjam != null
              ? Uri.parse(
                  'http://localhost:5000/api/peminjam/${widget.peminjam!.id}',
                )
              : url,
        );

        request.fields['nama'] = _namaController.text;
        request.fields['domisili'] = _domisiliController.text;
        request.fields['tanggal_booking'] = DateFormat(
          'yyyy-MM-dd',
        ).format(_tanggalBooking!);
        request.fields['tanggal_checkout'] = DateFormat(
          'yyyy-MM-dd',
        ).format(_tanggalCheckout!);
        request.fields['alat_ruangan_id'] = _selectedAlatRuanganId ?? '';

        if (_selectedStatus != null) {
          request.fields['status'] = _selectedStatus!;
        }

        // Web
        if (kIsWeb && _webImage != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              'foto_ktp',
              _webImage!,
              filename: 'ktp_web.jpg',
              contentType: MediaType('image', 'jpeg'),
            ),
          );
        }
        // Android / Windows
        else if (!kIsWeb && _selectedImage != null) {
          request.files.add(
            await http.MultipartFile.fromPath('foto_ktp', _selectedImage!.path),
          );
        }

        var response = await request.send();
        if (response.statusCode == 200) {
          if (!mounted) return;
          Navigator.pop(context);
          widget.onSuccess();
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Gagal menyimpan data')));
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.peminjam == null ? 'Tambah Peminjam' : 'Edit Peminjam',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Peminjam',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Nama harus diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _domisiliController,
                decoration: const InputDecoration(
                  labelText: 'Domisili',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Domisili harus diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildDateField('Tanggal Booking', _tanggalBooking, true),
              const SizedBox(height: 16),
              _buildDateField('Tanggal Checkout', _tanggalCheckout, false),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedAlatRuanganId,
                decoration: const InputDecoration(
                  labelText: 'Alat/Ruangan',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Pilih Alat/Ruangan'),
                  ),
                  ...widget.alatRuanganList.map(
                    (item) => DropdownMenuItem(
                      value: item.id.toString(),
                      child: Text('${item.nama} (${item.jenis})'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedAlatRuanganId = value == '' ? null : value;
                  });
                  // Debug log
                  print('Dropdown dipilih: $_selectedAlatRuanganId');
                },
              ),

              if (widget.peminjam != null) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                  ),
                  items: ['aktif', 'selesai', 'batal']
                      .map(
                        (status) => DropdownMenuItem(
                          value: status,
                          child: Text(status.toUpperCase()),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                ),
              ],
              const SizedBox(height: 16),
              _buildImageSection(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('BATAL'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('SIMPAN'),
        ),
      ],
    );
  }

  Widget _buildDateField(String label, DateTime? date, bool isBooking) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(context, isBooking),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 20),
                const SizedBox(width: 10),
                Text(
                  date != null
                      ? DateFormat('dd-MM-yyyy').format(date)
                      : 'Pilih Tanggal',
                  style: TextStyle(
                    color: date != null ? Colors.black : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Foto KTP'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _webImage != null
                ? Image.memory(_webImage!, fit: BoxFit.cover)
                : _selectedImage != null
                ? Image.file(_selectedImage!, fit: BoxFit.cover)
                : widget.peminjam?.fotoKtpPath != null
                ? Image.network(
                    'http://localhost:5000/uploads/${widget.peminjam!.fotoKtpPath}',
                    fit: BoxFit.cover,
                  )
                : const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.badge, size: 50, color: Colors.grey),
                        Text('Pilih Foto KTP'),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
