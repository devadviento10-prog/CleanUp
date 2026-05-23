import 'package:flutter/material.dart';

import 'services/payout_service.dart';

class AddBankAccount extends StatefulWidget {
  const AddBankAccount({super.key});

  @override
  State<AddBankAccount> createState() => _AddBankAccountState();
}

class _AddBankAccountState extends State<AddBankAccount> {
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController accountNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  bool isSaving = false;

  @override
  void dispose() {
    bankNameController.dispose();
    accountNameController.dispose();
    accountNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (bankNameController.text.trim().isEmpty ||
        accountNameController.text.trim().isEmpty ||
        accountNumberController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all bank fields')));
      return;
    }
    setState(() => isSaving = true);
    try {
      await PayoutService.instance.saveBankMethod(
        bankName: bankNameController.text,
        accountName: accountNameController.text,
        accountNumber: accountNumberController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bank account saved')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save bank account: $e')));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(height: 10),
              const Text('Add Bank Account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              TextField(
                controller: bankNameController,
                decoration: const InputDecoration(labelText: 'Bank Name', border: UnderlineInputBorder()),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: accountNameController,
                decoration: const InputDecoration(labelText: 'Account Name', border: UnderlineInputBorder()),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: accountNumberController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Account Number', hintText: '12345678', border: UnderlineInputBorder()),
              ),
              const SizedBox(height: 30),
              const Text(
                'Note: Payout is added automatically when jobs are completed. Use this bank method to prepare for future withdrawals.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  onPressed: isSaving ? null : _save,
                  child: isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Confirm', style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
