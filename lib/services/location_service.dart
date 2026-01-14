import 'package:flutter/material.dart';
import 'package:servicex/main.dart';
import 'package:servicex/utils/constant.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:nb_utils/nb_utils.dart';

Future<Position> getUserLocationPosition(BuildContext context) async {
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw '${language.lblEnableLocation}';
  }

  LocationPermission permission = await Geolocator.checkPermission();

  // Step 1: Show custom rationale if permission is denied (first time)
  if (permission == LocationPermission.denied) {
    bool userAccepted = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Location Access Required"),
        content: Text(
          "We use your location to show nearby services and improve your experience. "
          "Please allow location access in the next screen.",
        ),
        actions: [
          TextButton(
            child: Text("Cancel"),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: Text("Continue"),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (userAccepted != true) {
      throw 'User declined location explanation.';
    }

    // Step 2: Now request system permission
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      throw '${language.lblLocationPermissionDenied}';
    }
  }

  // Step 3: Handle deniedForever (can redirect to settings here)
  if (permission == LocationPermission.deniedForever) {
    await Geolocator.openAppSettings(); // ✅ Apple allows this only here
    throw '${language.lblLocationPermissionDeniedPermanently}';
  }

  // Step 4: Get current location
  return await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.high,
  ).catchError((e) async {
    return await Geolocator.getLastKnownPosition().then((value) async {
      if (value != null) {
        return value;
      } else {
        throw '${language.lblEnableLocation}';
      }
    }).catchError((e) {
      toast(e.toString());
    });
  });
}

Future<String> getUserLocation(BuildContext context) async {
  Position position = await getUserLocationPosition(context).catchError((e) {
    throw e.toString();
  });

  return await buildFullAddressFromLatLong(
    position.latitude,
    position.longitude,
  );
}

Future<String> buildFullAddressFromLatLong(
    double latitude, double longitude) async {
  List<Placemark> placeMark =
      await placemarkFromCoordinates(latitude, longitude).catchError((e) async {
    log(e);
    throw errorSomethingWentWrong;
  });

  setValue(LATITUDE, latitude);
  setValue(LONGITUDE, longitude);

  Placemark place = placeMark[0];
  log(place.toJson());

  String address = '';

  if (!place.name.isEmptyOrNull &&
      !place.street.isEmptyOrNull &&
      place.name != place.street) address = '${place.name.validate()}, ';
  if (!place.street.isEmptyOrNull)
    address = '$address${place.street.validate()}';
  if (!place.locality.isEmptyOrNull)
    address = '$address, ${place.locality.validate()}';
  if (!place.administrativeArea.isEmptyOrNull)
    address = '$address, ${place.administrativeArea.validate()}';
  if (!place.postalCode.isEmptyOrNull)
    address = '$address, ${place.postalCode.validate()}';
  if (!place.country.isEmptyOrNull)
    address = '$address, ${place.country.validate()}';

  setValue(CURRENT_ADDRESS, address);

  return address;
}