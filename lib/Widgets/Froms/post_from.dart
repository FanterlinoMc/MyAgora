import 'package:cache_manager/cache_manager.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/media_uploader.dart';
import '../button.dart';
import '../coming_soon.dart';
import '../text-styles.dart';
import '../text_filed.dart';

class AddPost extends StatefulWidget {
  final dynamic storeInfo;
  final dynamic postImage;
  const AddPost({super.key, this.storeInfo, this.postImage});

  @override
  State<AddPost> createState() => _ProductState();
}

class _ProductState extends State<AddPost> {
  final TextEditingController _description = TextEditingController();
  String? _uploadedImageUrl; // To store the uploaded image URL for preview

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Consumer(
        builder: (BuildContext context, ref, child) {
          final post = ref.read(postNotifire);
          final validators = ref.read(validatorProvider);

          return Center(
            child: SizedBox(
              width: ResponsiveValue(
                context,
                defaultValue: 500.0,
                conditionalValues: [
                  Condition.smallerThan(name: DESKTOP, value: size.width),
                ],
              ).value,
              child: CustomScrollView(
                slivers: [
                  ClowdSliverAppBar(
                    title: const Text(
                      "Add Post",
                      style: TextStyle(
                        fontSize: 25,
                        color: kIsWeb ? appBarColor : Colors.white,
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildListDelegate(
                      [
                        Column(
                          children: <Widget>[
                            const SizedBox(height: 15),
                            MyTextfiled(
                              color: validators.isDescriptionValid
                                  ? Colors.green
                                  : appBarColor,
                              validator: (value) =>
                                  validators.validateDescription(value!),
                              labelText: "Description",
                              hintText: "Enter a description",
                              controller: _description,
                              onChanged: (value) =>
                                  post.changePostcontent(value),
                            ),
                            const SizedBox(height: 20),
                            // Post Preview Section
                            if (_uploadedImageUrl != null ||
                                _description.text.isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // const Text(
                                  // "Post Preview",
                                  // style: TextStyle(
                                  // fontSize: 18,
                                  // fontWeight: FontWeight.bold,
                                  // ),
                                  // ),
                                  if (_description.text.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        _description.text,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 20),
                                  const SizedBox(height: 10),
                                  if (_uploadedImageUrl != null)
                                    Image.network(
                                      _uploadedImageUrl!,
                                      height: 200,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                ],
                              ),
                            // MediaUploader for uploading images
                            MediaUploader(
                              storageFolder: 'Posts',
                              onUploadSuccess: (String url) {
                                setState(() {
                                  _uploadedImageUrl =
                                      url; // Set the preview URL
                                });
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
                            const SizedBox(height: 20),
                            CloudButton(
                              color: validators.isValid
                                  ? Colors.green
                                  : appBarColor,
                              name: "Post",
                              onPressed: () async {
                                if (validators.isDescriptionValid) {
                                  post.changeStoreName(
                                      await ReadCache.getString(key: "name") ??
                                          '');
                                  post.changeStoreProfile(
                                      await ReadCache.getString(
                                              key: "photoUrl") ??
                                          '');
                                  post.changePostCategory(
                                      await ReadCache.getString(
                                              key: "routeId") ??
                                          '');
                                  post.changePostImage(_uploadedImageUrl ?? '');
                                  post.savePost();
                                  _description.clear();
                                  setState(() {
                                    _uploadedImageUrl = null; // Clear preview
                                  });
                                  ref.refresh(productPro);
                                }
                              },
                            ),
                          ],
                        ),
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
  }
}
