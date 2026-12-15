import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:small_stores_test/views/product.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/product_api.dart';
import '../services/type_api.dart';
import 'appbar.dart';
import 'drawer.dart';
import '../models/productmodel.dart';
import '../models/typemodel.dart';
import '../models/usermodel.dart';
import '../core/theme/style.dart';
import '../core/constants/variables.dart';

class EditProduct extends StatefulWidget {
  final User user;
  final ProductModel product;
  final int class_id;

  const EditProduct({
    Key? key,
    required this.product,
    required this.user,
    required this.class_id,
  }) : super(key: key);

  @override
  _EditProduct createState() => _EditProduct();
}

class _EditProduct extends State<EditProduct> {
  final TextEditingController _productNameController = TextEditingController();
  final TextEditingController _productPriceController = TextEditingController();
  final TextEditingController _productNoteController = TextEditingController();
  final TextEditingController _productImageController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  List<ProductType> _productTypes = [];
  ProductType? _selectedType;
  bool _productAvailable = false;
  bool _isLoading = true;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final typeApi = TypeApi(apiService: ApiService(client: http.Client()));
    final types = await typeApi.getTypeClasses(widget.class_id);

    setState(() {
      _productTypes = types;
      _selectedType = types.firstWhere(
        (type) => type.id == widget.product.type_id,
      );
      _productNameController.text = widget.product.product_name;
      _productPriceController.text = widget.product.product_price.toString();
      _productNoteController.text = widget.product.product_description;
      _productAvailable = widget.product.product_available == 1;
      _productImageController.text = widget.product.product_photo_1;
      _isLoading = false;
    });
  }

  // دالة للحصول على الاسم المترجم للنوع
  String _getTranslatedTypeName(ProductType type) {
    return language_app == "ar"
        ? type.type_name
        : (type.type_name_english ?? type.type_name);
  }

  Uint8List? _productImageBytes; // إضافة متغير لتخزين bytes الصورة

  //final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50, // تقليل الجودة
      maxWidth: 800, // تحديد العرض الأقصى
      maxHeight: 800, // تحديد الطول الأقصى
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      if (bytes.length > 4 * 1024 * 1024) {
        // 4MB كحد أقصى
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(a_image_too_large)));
        return;
      }
      setState(() {
        _productImageBytes = bytes;
        _productImageController.text = pickedFile.name;
      });
    }
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _productPriceController.dispose();
    _productNoteController.dispose();
    _productImageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: CustomAppBar(),
      drawer: CustomDrawer(user: widget.user),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              image_logo_b,
              SizedBox(height: 16),
              Text(a_edit_product_s, style: style_text_titel),
              SizedBox(height: 16),
              TextFormField(
                controller: _productNameController,
                decoration: InputDecoration(
                  labelText: a_product_name_s,
                  prefixIcon: Icon(Icons.sell),
                ),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? "يرجى ادخال اسم المنتج"
                            : null,
              ),
              SizedBox(height: 16),
              // نوع المنتج - القائمة المنسدلة
              DropdownButtonFormField<ProductType>(
                value: _selectedType,
                decoration: InputDecoration(
                  labelText: a_product_type_label,
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                items:
                    _productTypes.map((type) {
                      return DropdownMenuItem<ProductType>(
                        value: type,
                        child: Text(
                          _getTranslatedTypeName(type),
                          style: style_text_normal,
                        ),
                      );
                    }).toList(),
                onChanged: (newType) {
                  setState(() {
                    _selectedType = newType;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return a_please_select_product_type;
                  }
                  return null;
                },
                isExpanded: true,
                hint: Text(
                  a_please_select_product_type,
                  style: style_text_normal,
                ),
              ),
              SizedBox(height: 8),
              TextFormField(
                controller: _productNoteController,
                maxLength: 255,
                decoration: InputDecoration(
                  labelText: a_product_note_s,
                  prefixIcon: Icon(Icons.sticky_note_2_rounded),
                ),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? a_please_enter_product_overview
                            : null,
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _productPriceController,
                decoration: InputDecoration(
                  labelText: a_product_monye_s,
                  prefixIcon: Icon(Icons.monetization_on),
                ),
                inputFormatters: [
                  LengthLimitingTextInputFormatter(25),
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
                ],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return a_please_enter_product_price;
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              SwitchListTile(
                title: Text(
                  a_product_stati_s,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                value: _productAvailable,
                onChanged: (bool value) {
                  setState(() {
                    _productAvailable = value;
                  });
                },
                activeColor: color_main, // لون عندما يكون في حالة "on"
                inactiveTrackColor:
                    Colors.grey[300], // لون المسار عندما يكون في حالة "off"
                contentPadding: EdgeInsets.only(left: 8), // تعديل المسافة
              ),

              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _productImageController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: a_product_logo_s,
                        prefixIcon: Icon(Icons.image),
                      ),
                      keyboardType: TextInputType.name,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return a_please_enter_product_image;
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(width: 8),
                  ElevatedButton(
                    style: styleButton(color_main),
                    onPressed: _pickImage,
                    child: Text(a_edit_b),
                  ),
                ],
              ),
              /*// بعد حقل اختيار الصورة
              if (_productImageBytes != null)
                Container(
                  margin: EdgeInsets.only(top: 10),
                  height: 100,
                  width: 100,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Image.memory(_productImageBytes!, fit: BoxFit.cover),
                )
              else
                Text(
                  "لم يتم اختيار صورة",
                  style: TextStyle(color: Colors.red),
                ),*/
              SizedBox(height: 16),
              SizedBox(
                width: MediaQuery.of(context).size.width / 3,
                child: ElevatedButton(
                  style: styleButton(color_main),
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      try {
                        await ProductApi(
                          apiService: ApiService(client: http.Client()),
                        ).updateProduct(
                          widget.product.id,
                          store_id: widget.product.store_id,
                          product_name: _productNameController.text,
                          type_id: _selectedType!.id,
                          product_description: _productNoteController.text,
                          product_price: _productPriceController.text,
                          product_available: _productAvailable ? 1 : 0,
                          product_state: widget.product.product_state,
                          // مرّرها فقط إذا في صورة جديدة
                          product_photo_bytes_1:
                              _productImageBytes, // ممكن تكون null -> ما تنرسل
                        );

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(a_product_updated_success)),
                        );
                        Navigator.pop(context);
                      } catch (e) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }
                  },
                  child: Text(a_edit_b),
                ),
              ),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
