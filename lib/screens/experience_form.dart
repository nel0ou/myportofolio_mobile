import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();

  DateTime? _startedAt;
  DateTime? _endedAt;

  bool _isSaving = false;

  String? _formatDate(DateTime? date) {
    if (date == null) return null;

    return date.toIso8601String().split('T').first;
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Field ini wajib diisi.';
    }
    return null;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startedAt : _endedAt) ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startedAt = selected;
      } else {
        _endedAt = selected;
      }
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveExperience() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final start = _startedAt;
    final end = _endedAt;

    if (start != null && end != null && end.isBefore(start)) {
      _showMessage('Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final loggedIn = await ensureLoggedIn(context);

      if (!mounted || !loggedIn) return;

      final authState = context.read<AuthState>();
      final apiClient = context.read<ApiClient>();
      final token = authState.token;

      if (token == null) return;

      final experience = Experience(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _categoryController.text.trim(),
        startedAt: _formatDate(_startedAt),
        endedAt: _formatDate(_endedAt),
      );

      await apiClient.createExperience(experience, token: token);

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Berhasil!'),
            content: const Text('Experience berhasil disimpan ke Django.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401) {
        context.read<AuthState>().clearSession();

        _showMessage('Sesi berakhir. Silakan login kembali.');

        final loggedIn = await ensureLoggedIn(context);

        if (!mounted) return;

        if (loggedIn) {
          _showMessage('Login berhasil. Silakan tekan Save kembali.');
        }
      } else if (error.statusCode == 403) {
        _showMessage('Akun tidak memiliki izin menambah Experience.');
      } else {
        _showMessage(
          'Gagal menyimpan: ${error.statusCode} '
          '${error.message}',
        );
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Terjadi kesalahan: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Experience'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Center(
              child: Icon(
                Icons.work_outline,
                size: 64,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Add New Experience',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              validator: _validateRequired,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.title),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              validator: _validateRequired,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _categoryController,
              validator: _validateRequired,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Start Date'),
              subtitle: Text(
                _formatDate(_startedAt) ?? 'Select start date (optional)',
              ),
              onTap: () => _pickDate(isStart: true),
              trailing: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  setState(() => _startedAt = null);
                },
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('End Date'),
              subtitle: Text(
                _formatDate(_endedAt) ?? 'Select end date (optional)',
              ),
              onTap: () => _pickDate(isStart: false),
              trailing: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  setState(() => _endedAt = null);
                },
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveExperience,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save Experience'),
            ),
          ],
        ),
      ),
    );
  }
}
