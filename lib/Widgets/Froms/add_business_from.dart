import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Models/store.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/media_uploader.dart';
import '../../providers/validator_provider.dart';
import '../button.dart';
import '../drop_down.dart';
import '../text-styles.dart';
import '../text_filed.dart';

class AddBusiness extends StatefulWidget {
  final StoreModel? storeModel;
  final DocumentSnapshot? storeInfo;
  const AddBusiness({
    super.key,
    this.storeModel,
    this.storeInfo,
  });

  @override
  State<AddBusiness> createState() => _AddBusinessState();
}

class _AddBusinessState extends State<AddBusiness> {
  final TextEditingController _businessName = TextEditingController();

  final TextEditingController _city = TextEditingController();

  final TextEditingController _businessPhone = TextEditingController();

  final TextEditingController _businessAdress = TextEditingController();

  final TextEditingController _businessEmail = TextEditingController();

  final TextEditingController _webAdress = TextEditingController();

  final TextEditingController _workingHours = TextEditingController();
  final TextEditingController _productTypeController0 = TextEditingController();
  final TextEditingController _productTypeController1 = TextEditingController();
  final TextEditingController _productTypeController2 = TextEditingController();
  @override
  // @override
  // void initState() {
  //   if (widget.storeInfo == null) {
  //     _businessName.text = "";
  //     _city.text = "";
  //     _businessPhone.text = "";
  //     _businessAdress.text = "";
  //     _businessEmail.text = "";
  //     _webAdress.text = "";
  //     _businessName.text = "";
  //     _workingHours.text = "";
  //     FutureProvider((ref) {
  //       final productProvider = ref.read(storeProvider);
  //       return productProvider.laodStores(widget.storeModel!);
  //     });
  //   } else {
  //     _businessName.text = widget.storeInfo?["businessName"];
  //     _city.text = widget.storeInfo?["city"];
  //     _businessPhone.text = widget.storeInfo?["businessPhone"];
  //     _businessAdress.text = widget.storeInfo?["businesaddress"];
  //     _businessEmail.text = widget.storeInfo?["businessEmail"];
  //     _webAdress.text = widget.storeInfo?["webAddress"];
  //     _businessName.text = widget.storeInfo?["businessName"];
  //     _workingHours.text = widget.storeInfo?["workingHours"];
  //     FutureProvider((ref) {
  //       final productProvider = ref.read(storeProvider);
  //       return productProvider.laodStores(widget.storeModel!);
  //     });
  //   }
  //   super.initState();
  // }

  void dispose() {
    _businessName.dispose();
    _city.dispose();
    _businessPhone.dispose();
    _businessAdress.dispose();
    _businessEmail.dispose();
    _webAdress.dispose();
    _businessName.dispose();
    _workingHours.dispose();
    _productTypeController0.dispose();
    _productTypeController1.dispose();
    _productTypeController2.dispose();
    super.dispose();
  }

  UploadTask? task;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: Consumer(
            builder: (context, ref, child) {
              final store = ref.watch(storeNotifer.notifier);
              final validators = ref.read(validatorProvider);

              return Center(
                child: SizedBox(
                  width: _getResponsiveWidth(context),
                  child: CustomScrollView(
                    slivers: <Widget>[
                      _buildAppBar(context),
                      SliverList(
                        delegate: SliverChildListDelegate(
                          <Widget>[
                            _buildHeader(),
                            MyTextfiled(
                              validator: (value) =>
                                  validators.validateBusinessName(value!),
                              color: validators.isNameValid
                                  ? Colors.green
                                  : appBarColor,
                              labelText: "Business Name",
                              hintText: "Enter business name",
                              onChanged: (value) =>
                                  store.changeBusinessName(value),
                              controller: _businessName,
                            ),
                            MyTextfiled(
                              maxLength: 11,
                              color: validators.isPhoneValid
                                  ? Colors.green
                                  : appBarColor,
                              validator: (value) =>
                                  validators.validateBusinessPhone(value!),
                              labelText: "Business Phone",
                              hintText: "Enter phone number",
                              keyboardType: TextInputType.phone,
                              onChanged: (value) =>
                                  store.changeBusinessPhone(value),
                              controller: _businessPhone,
                            ),
                            MyTextfiled(
                              validator: (value) =>
                                  validators.validateBusinessAddress(value!),
                              color: validators.isAddressValid
                                  ? Colors.green
                                  : appBarColor,
                              labelText: "Business Address",
                              hintText: "Enter business address",
                              onChanged: (value) =>
                                  store.cahangeBusinessAdress(value),
                              controller: _businessAdress,
                            ),
                            const Padding(
                              padding: EdgeInsets.only(
                                  top: 10, bottom: 10, left: 10, right: 10),
                              child: DropDown(),
                            ),
                            MyTextfiled(
                              color: validators.isCityValid
                                  ? Colors.green
                                  : appBarColor,
                              validator: (value) =>
                                  validators.validateBusinessCity(value!),
                              labelText: "City",
                              hintText: "Enter city name",
                              onChanged: (value) => store.changeCity(value),
                              controller: _city,
                            ),
                            MyTextfiled(
                              color: validators.isHoursValid
                                  ? Colors.green
                                  : appBarColor,
                              validator: (value) =>
                                  validators.validateWorkingHours(value!),
                              labelText: "Working Hours",
                              hintText: "Ex: 9:00 AM - 5:00 PM",
                              onChanged: (value) =>
                                  store.changeWorkingHours(value),
                              controller: _workingHours,
                            ),
                            MyTextfiled(
                              color: validators.isWebValid
                                  ? Colors.green
                                  : appBarColor,
                              validator: (value) =>
                                  validators.validateBusinessWeb(value!),
                              labelText: "Web Address",
                              hintText: "https://example.com (Optional)",
                              onChanged: (value) =>
                                  store.changeWebAddress(value),
                              controller: _webAdress,
                            ),
                            const SizedBox(height: 6),
                            // Example usage in a widget
                            MediaUploader(
                              storageFolder: 'business',
                              onUploadSuccess: (String url) {
                                // Handle the download URL
                                print('File uploaded: $url');
                              },
                              maxFileSizeMB: 10.0,
                              allowedExtensions: const [
                                'jpg',
                                'jpeg',
                                'png',
                                'gif'
                              ],
                            ),
                            CloudButton(
                              color: _isFormValid(validators)
                                  ? Colors.green
                                  : appBarColor,
                              name: "Next",
                              onPressed: _isFormValid(validators)
                                  ? () => _handleSubmit(store, context)
                                  : null,
                            ),
                            const SignOutButton(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  bool _isFormValid(ValidatorProvider validators) {
    return validators.isNameValid &&
        validators.isPhoneValid &&
        validators.isAddressValid &&
        validators.isCityValid &&
        validators.isHoursValid &&
        (validators.isWebValid || _webAdress.text.isEmpty); // Web is optional
  }

  void _handleSubmit(dynamic store, BuildContext context) async {
    try {
      await store.getLocationPro();
      await store.saveUserBusiness();
      if (mounted) {
        context.go('/ProductType');
      }
    } catch (e) {
      debugPrint('Error saving business: $e');
    }
  }

  Widget _buildHeader() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(15.0),
        child: Text(
          "Enter your Business Details",
          style: TextStyle(
            fontSize: 25,
            color: appBarColor,
          ),
        ),
      ),
    );
  }

  double _getResponsiveWidth(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ResponsiveValue(
      context,
      defaultValue: 500.0,
      conditionalValues: [
        Condition.smallerThan(
          name: DESKTOP,
          value: size.width,
        ),
      ],
    ).value;
  }

  Widget _buildAppBar(BuildContext context) {
    return const SliverAppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      expandedHeight: 50,
    );
  }
}

class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInProvider = ref.watch(signInWithGoogleProvider);

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
      onPressed: () async {
        try {
          await signInProvider.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Signed out successfully'),
              backgroundColor: Colors.green,
            ),
          );
          // Navigate to the login screen or home page
          Navigator.of(context).pushReplacementNamed('/Login');
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error signing out: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: const Text(
        'Sign Out',
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
    );
  }
}
