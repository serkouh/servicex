import 'package:servicex/main.dart';
import 'package:servicex/network/rest_apis.dart';
import 'package:servicex/utils/configs.dart';
import 'package:servicex/utils/images.dart';
import 'package:flutterwave_standard/flutterwave.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:uuid/uuid.dart';

import '../model/payment_gateway_response.dart';

class FlutterWaveServiceNew {
  final Customer customer = Customer(
    name: appStore.userName,
    phoneNumber: appStore.userContactNumber,
    email: appStore.userEmail,
  );

  void checkout({
    required PaymentSetting paymentSetting,
    required num totalAmount,
    required Function(Map) onComplete,
  }) async {
    String transactionId = Uuid().v1();
    String flutterWavePublicKey = '';
    String flutterWaveSecretKey = '';

    if (paymentSetting.isTest == 1) {
      flutterWavePublicKey =
          paymentSetting.testValue!.flutterwavePublic.validate();
      flutterWaveSecretKey =
          paymentSetting.testValue!.flutterwaveSecret.validate();
    } else {
      flutterWavePublicKey =
          paymentSetting.liveValue!.flutterwavePublic.validate();
      flutterWaveSecretKey =
          paymentSetting.liveValue!.flutterwaveSecret.validate();
    }

    Flutterwave flutterWave = Flutterwave(
      publicKey: flutterWavePublicKey,
      currency: appConfigurationStore.currencyCode,
      redirectUrl: BASE_URL,
      txRef: transactionId,
      amount: totalAmount
          .validate()
          .toStringAsFixed(appConfigurationStore.priceDecimalPoint),
      customer: customer,
      paymentOptions: "card, payattitude, barter",
      customization:
          Customization(title: language.payWithFlutterWave, logo: appLogo),
      isTestMode: paymentSetting.isTest == 1,
    );

    await flutterWave.charge(getContext).then((value) {
      if (value.status == "successful") {
        appStore.setLoading(true);

        verifyPayment(
                transactionId: value.transactionId.validate(),
                flutterWaveSecretKey: flutterWaveSecretKey)
            .then((v) {
          if (v.status == "success") {
            onComplete.call({
              'transaction_id': value.transactionId.validate(),
            });
          } else {
            appStore.setLoading(false);
            toast(language.transactionFailed);
          }
        }).catchError((e) {
          appStore.setLoading(false);

          toast(e.toString());
        });
      } else {
        toast(language.lblTransactionCancelled);
        appStore.setLoading(false);
      }
    });
  }
}
