import 'dart:io';

import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:servicex/network/network_utils.dart';

class PaymentSelectionWidget extends StatefulWidget {
  final Function(
    int?,
    PlatformFile?,
  ) onBankAndPdfSelected;

  const PaymentSelectionWidget({super.key, required this.onBankAndPdfSelected});

  @override
  State<PaymentSelectionWidget> createState() => _PaymentSelectionWidgetState();
}

class _PaymentSelectionWidgetState extends State<PaymentSelectionWidget> {
  String paymentMethod = 'cash';
  BankAccount? selectedBank;
  PlatformFile? uploadedFile;
  List<BankAccount> bankAccounts = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchBankAccounts();
  }

  Future<void> fetchBankAccounts() async {
    print("Bearer ${HttpHeaders.authorizationHeader}");
    try {
      final response = await Dio().get(
        'https://servicex.devarch-digital.com/api/admin-bank-details',
        options: Options(
          headers: buildHeaderTokens(),
        ),
      );

      if (response.statusCode == 200 && response.data['status'] == true) {
        List list = response.data['data'];
        setState(() {
          bankAccounts = list.map((e) => BankAccount.fromJson(e)).toList();
          isLoading = false;
        });
      } else {
        toast('Erreur lors du chargement');
        setState(() => isLoading = false);
      }
    } catch (e) {
      toast('Erreur: ${e.toString()}');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Choisissez le mode de paiement:', style: boldTextStyle()),
        8.height,
        Row(
          children: [
            _optionTile('Cash', 'cash'),
            16.width,
            _optionTile('Bank', 'bank'),
          ],
        ),
        if (paymentMethod == 'bank') ...[
          16.height,
          Text('Choisissez une banque:', style: boldTextStyle(size: 14)),
          8.height,
          ...bankAccounts.map((bank) => GestureDetector(
                onTap: () => setState(() => selectedBank = bank),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(14),
                  decoration: boxDecorationDefault(
                    color: selectedBank == bank
                        ? context.cardColor
                        : context.scaffoldBackgroundColor,
                    borderRadius: radius(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bank.bankName, style: boldTextStyle()),
                      4.height,
                      Text("Titulaire: ${bank.accountHolderName}",
                          style: secondaryTextStyle()),
                      Text("Numéro: ${bank.accountNumber}",
                          style: secondaryTextStyle()),
                    ],
                  ),
                ),
              )),
          if (selectedBank != null) ...[
            16.height,
            Text('Téléchargez la preuve de paiement (PDF):',
                style: boldTextStyle(size: 14)),
            8.height,
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: Text(uploadedFile != null
                  ? 'Fichier: ${uploadedFile!.name}'
                  : 'Télécharger un fichier'),
              onPressed: () async {
                FilePickerResult? result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['pdf'],
                );
                if (result != null && result.files.isNotEmpty) {
                  setState(() {
                    uploadedFile = result.files.first;
                  });
                  widget.onBankAndPdfSelected(
                      selectedBank?.id ?? 0, uploadedFile); // Pass to parent
                }
              },
            ),
          ]
        ],
      ],
    );
  }

  Widget _optionTile(String label, String value) {
    bool isSelected = paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => paymentMethod = value),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
        decoration: boxDecorationDefault(
          color:
              isSelected ? context.cardColor : context.scaffoldBackgroundColor,
          borderRadius: radius(4),
        ),
        child: Text(label, style: boldTextStyle(size: 12)),
      ),
    );
  }
}

class BankAccount {
  final int id;
  final String bankName;
  final String accountHolderName;
  final String accountNumber;
  final String ifscCode;
  final String branchName;
  final String swiftCode;
  final String additionalDetails;

  BankAccount({
    required this.id,
    required this.bankName,
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifscCode,
    required this.branchName,
    required this.swiftCode,
    required this.additionalDetails,
  });

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    return BankAccount(
      id: json['id'],
      bankName: json['bank_name'],
      accountHolderName: json['account_holder_name'],
      accountNumber: json['account_number'],
      ifscCode: json['ifsc_code'],
      branchName: json['branch_name'],
      swiftCode: json['swift_code'],
      additionalDetails: json['additional_details'],
    );
  }
}
