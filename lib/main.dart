import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;


import 'products.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Manager',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: const Restful(),
    );
  }
}

class Restful extends StatefulWidget {
  const Restful({super.key});

  @override
  State<Restful> createState() => _RestfulState();
}

class _RestfulState extends State<Restful> {

  final String _baseUrl = "http://localhost:8001"; // Prof. Docker default port

  // States for checking slices and boolean _isLoading for auto refreshing
  List<Product> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  // CRUD Areas

  // READ (GET)
  Future<void> fetchProducts() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final response = await http.get(Uri.parse('$_baseUrl/products'));

      if (response.statusCode == 200) {
        List<dynamic> jsonList = jsonDecode(response.body);
        setState(() {
          _products = jsonList.map((json) => Product.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        throw Exception("Failed to load your products");
      }
    } catch (e) {
      print(e);
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  // CREATE (POST)
  Future<void> createProduct(Product product) async {
    try {
      final response = await http.post(
        Uri.parse("$_baseUrl/products"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(product.toJson()),
      );
      if (response.statusCode == 200 || response.statusCode == 201) { // API might return 200 or 201 for creation
        _showSnackBar('Product created successfully!');
        fetchProducts();
      } else {
        throw Exception("Failed to create product. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print(e);
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  // UPDATE (PUT)
  Future<void> updateProduct(Product product) async {
    try {
      final response = await http.put(
        Uri.parse("$_baseUrl/products/${product.id}"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(product.toJson()),
      );
      if (response.statusCode == 200) {
        _showSnackBar('Product updated successfully!');
        fetchProducts();
      } else {
        throw Exception("Failed to update product. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print(e);
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  // DELETE (DELETE)
  Future<void> deleteProduct(int id) async {
    try {
      final response = await http.delete(Uri.parse("$_baseUrl/products/$id"));
      if (response.statusCode == 200) {
        _showSnackBar('Product deleted successfully!');
        fetchProducts();
      } else {
        throw Exception("Failed to delete product. Status code: ${response.statusCode}");
      }
    } catch (e) {
      print(e);
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  // UI Helper

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
    ));
  }

  // Dialog for Creating or Updating a product
  void _showProductDialog({Product? product}) {
    final _nameController = TextEditingController(text: product?.name);
    final _descriptionController = TextEditingController(text: product?.description);
    final _priceController = TextEditingController(text: product?.price.toString());
    final isUpdating = product != null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isUpdating ? 'Edit Product' : 'Add Product'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _nameController, decoration: InputDecoration(labelText: 'Name')),
              TextField(controller: _descriptionController, decoration: InputDecoration(labelText: 'Description')),
              TextField(
                controller: _priceController,
                decoration: InputDecoration(labelText: 'Price'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final newProduct = Product(
                  id: isUpdating ? product.id : 0, // Server will assign ID if new
                  name: _nameController.text,
                  description: _descriptionController.text,
                  price: double.tryParse(_priceController.text) ?? 0.0,
                );

                if (isUpdating) {
                  updateProduct(newProduct);
                } else {
                  createProduct(newProduct);
                }
                Navigator.of(context).pop();
              },
              child: Text(isUpdating ? 'Update' : 'Create'),
            ),
          ],
        );
      },
    );
  }

  // Screen Builder //

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Stocks Manager'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: fetchProducts, // Refresh Buttons
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return Card(
            margin: EdgeInsets.all(8.0),
            child: ListTile(
              title: Text(product.name),
              subtitle: Text('${product.description}\nPrice: \$${product.price.toStringAsFixed(2)}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit, color: Colors.amber),
                    onPressed: () => _showProductDialog(product: product),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () => deleteProduct(product.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProductDialog(),
        child: Icon(Icons.add),
        tooltip: 'Add Product',
      ),
    );
  }
}