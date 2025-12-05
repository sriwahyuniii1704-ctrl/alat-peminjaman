import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import '../models/alat_ruangan.dart';

class CrudAlatDialog extends StatefulWidget {
  final AlatRuangan? alatRuangan;
  final Function onSuccess;

  const CrudAlatDialog({Key? key, this.alatRuangan, required this.onSuccess})
    : super(key: key);

  @override
  _CrudAlatDialogState createState() => _CrudAlatDialogState();
}

class _CrudAlatDialogState extends State<CrudAlatDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  String? _selectedJenis;
  bool _isLoading = false;
  Uint8List? _webImage;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    if (widget.alatRuangan != null) {
      _namaController.text = widget.alatRuangan!.nama;
      _selectedJenis = widget.alatRuangan!.jenis;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (kIsWeb) {
        // WEB
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _webImage = bytes;
        });
      } else {
        // ANDROID / WINDOWS
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate() && _selectedJenis != null) {
      setState(() {
        _isLoading = true;
      });

      try {
        var url = Uri.parse('http://localhost:5000/api/alat-ruangan');
        var request = http.MultipartRequest(
          widget.alatRuangan == null ? 'POST' : 'PUT',
          widget.alatRuangan != null
              ? Uri.parse(
                  'http://localhost:5000/api/alat-ruangan/${widget.alatRuangan!.id}',
                )
              : url,
        );

        request.fields['nama'] = _namaController.text;
        request.fields['jenis'] = _selectedJenis!;

        // UPLOAD GAMBAR UNTUK WEB
        if (kIsWeb && _webImage != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              'foto',
              _webImage!,
              filename: 'upload.jpg',
            ),
          );
        }
        // UPLOAD GAMBAR UNTUK ANDROID / WINDOWS
        else if (!kIsWeb && _selectedImage != null) {
          request.files.add(
            await http.MultipartFile.fromPath('foto', _selectedImage!.path),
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
        widget.alatRuangan == null
            ? 'Tambah Alat/Ruangan'
            : 'Edit Alat/Ruangan',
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
                  labelText: 'Nama Alat/Ruangan',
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
              DropdownButtonFormField<String>(
                value: _selectedJenis,
                decoration: const InputDecoration(
                  labelText: 'Jenis',
                  border: OutlineInputBorder(),
                ),
                items: ['alat', 'ruangan']
                    .map(
                      (jenis) => DropdownMenuItem(
                        value: jenis,
                        child: Text(jenis.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedJenis = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Jenis harus dipilih';
                  }
                  return null;
                },
              ),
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

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Foto Barang/Ruangan'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _buildImagePreview(),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    // WEB
    if (kIsWeb) {
      if (_webImage != null) {
        return Image.memory(_webImage!, fit: BoxFit.cover);
      }

      if (widget.alatRuangan?.fotoPath != null) {
        return Image.network(
          'http://localhost:5000/uploads/${widget.alatRuangan!.fotoPath}',
          fit: BoxFit.cover,
        );
      }

      return _placeholder();
    }

    // MOBILE / WINDOWS
    if (_selectedImage != null) {
      return Image.file(_selectedImage!, fit: BoxFit.cover);
    }

    if (widget.alatRuangan?.fotoPath != null) {
      return Image.network(
        'http://localhost:5000/uploads/${widget.alatRuangan!.fotoPath}',
        fit: BoxFit.cover,
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate, size: 50, color: Colors.grey),
          Text('Pilih Foto'),
        ],
      ),
    );
  }
}
