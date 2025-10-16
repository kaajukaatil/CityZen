import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

// --- Configuration ---
// This is the public URL provided by ngrok that points to the backend server.
const String backendUrl =
    'https://293089a5537b.ngrok-free.app/api'; // <<< CRUCIAL: PASTE THE LIVE NGROK URL HERE

void main() {
  runApp(const CityZenApp());
}

// --- Category Definition ---
class ReportCategory {
  final String name;
  final IconData icon;

  const ReportCategory({required this.name, required this.icon});
}

// The list of available categories
final List<ReportCategory> reportCategories = [
  const ReportCategory(name: 'Road & Infrastructure', icon: Icons.traffic),
  const ReportCategory(name: 'Sewage & Water', icon: Icons.water_drop),
  const ReportCategory(name: 'Waste Management', icon: Icons.delete),
  const ReportCategory(name: 'Streetlights', icon: Icons.lightbulb),
  const ReportCategory(name: 'Public Safety', icon: Icons.local_police),
  const ReportCategory(name: 'Other', icon: Icons.category),
];

class CityZenApp extends StatelessWidget {
  const CityZenApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CityZen',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue[800]!),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}

// --- Login Screen ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  void _login() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      Future.delayed(const Duration(seconds: 1), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.location_city,
                    size: 80,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome to CityZen',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Report civic issues in your area.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 40),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _login,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Login',
                              style: TextStyle(fontSize: 18)),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Main App Screen ---
class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static final List<Widget> _widgetOptions = <Widget>[
    const MapViewScreen(),
    const MyReportsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'Map View',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'My Reports',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue[800],
        onTap: _onItemTapped,
      ),
    );
  }
}

// --- Map View Screen ---
class MapViewScreen extends StatefulWidget {
  const MapViewScreen({Key? key}) : super(key: key);

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  Set<Marker> _markers = {};
  bool _isLoading = true;
  String? _errorMessage;

  static const LatLng _kattankulathur = LatLng(12.8231, 80.0444);

  @override
  void initState() {
    super.initState();
    _fetchIssues();
  }

  Future<void> _fetchIssues() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // FIX: Add the 'ngrok-skip-browser-warning' header to bypass the ngrok interstitial page.
      final response = await http.get(
        Uri.parse('$backendUrl/issues'),
        headers: {
          'ngrok-skip-browser-warning': 'true',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> issuesJson = json.decode(response.body);
        final Set<Marker> markers = issuesJson.map((issue) {
          final lat = issue['latitude'] as double;
          final lon = issue['longitude'] as double;
          final status = issue['status'] as String;
          final categoryName = issue['category'] as String;

          BitmapDescriptor markerColor;
          switch (status) {
            case 'Resolved':
              markerColor = BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen);
              break;
            case 'In Progress':
              markerColor = BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange);
              break;
            default: // Pending
              markerColor = BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueRed);
          }

          return Marker(
            markerId: MarkerId(issue['id'].toString()),
            position: LatLng(lat, lon),
            infoWindow: InfoWindow(
              title: issue['title'] as String,
              snippet: 'Category: $categoryName - Status: $status',
            ),
            icon: markerColor,
          );
        }).toSet();

        setState(() {
          _markers = markers;
        });
      } else {
        throw Exception('Failed to load issues from server.');
      }
    } catch (e) {
      print('Error fetching issues: $e');
      setState(() {
        _errorMessage = 'Error fetching issues: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateAndRefresh() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReportIssueScreen()),
    );
    if (result == true) {
      _fetchIssues();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CityZen Map View'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchIssues,
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _kattankulathur,
              zoom: 14,
            ),
            markers: _markers,
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
          if (_errorMessage != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.redAccent,
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateAndRefresh,
        label: const Text('Report Issue'),
        icon: const Icon(Icons.camera_alt),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// --- Report Issue Screen ---
class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({Key? key}) : super(key: key);

  @override
  _ReportIssueScreenState createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  File? _image;
  Position? _currentPosition;
  bool _isSubmitting = false;
  ReportCategory? _selectedCategory;

  Future<void> _getImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentPosition = position;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get location: $e')),
      );
    }
  }

  Future<void> _submitReport() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a category')),
        );
        return;
      }
      if (_image == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an image')),
        );
        return;
      }
      if (_currentPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please get your current location')),
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      try {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse('$backendUrl/issues'),
        );

        // FIX: Add the 'ngrok-skip-browser-warning' header to bypass the ngrok interstitial page.
        request.headers['ngrok-skip-browser-warning'] = 'true';

        request.fields['title'] = _titleController.text;
        request.fields['description'] = _descriptionController.text;
        request.fields['latitude'] = _currentPosition!.latitude.toString();
        request.fields['longitude'] = _currentPosition!.longitude.toString();
        request.fields['category'] = _selectedCategory!.name;

        request.files.add(
          await http.MultipartFile.fromPath('image', _image!.path),
        );

        final response = await request.send();

        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Report Submitted Successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          final responseBody = await response.stream.bytesToString();
          throw Exception(
              'Failed to submit report. Status: ${response.statusCode}, Body: $responseBody');
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      } finally {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report a New Issue')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<ReportCategory>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: reportCategories.map((category) {
                  return DropdownMenuItem<ReportCategory>(
                    value: category,
                    child: Row(
                      children: [
                        Icon(category.icon,
                            color: Theme.of(context).primaryColor),
                        const SizedBox(width: 10),
                        Text(category.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (category) {
                  setState(() {
                    _selectedCategory = category;
                  });
                },
                validator: (value) =>
                    value == null ? 'Please select a category' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title / Headline',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a description' : null,
              ),
              const SizedBox(height: 16),
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: _image == null
                      ? const Text('No Image Selected')
                      : Image.file(_image!, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _getImage(ImageSource.camera),
                    icon: const Icon(Icons.camera),
                    label: const Text('Camera'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _getImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _currentPosition == null
                              ? 'Location not set'
                              : 'Lat: ${_currentPosition!.latitude.toStringAsFixed(4)}, Lon: ${_currentPosition!.longitude.toStringAsFixed(4)}',
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.my_location),
                        onPressed: _getCurrentLocation,
                        tooltip: 'Get Current Location',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _isSubmitting
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submitReport,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      child: const Text('Submit Report'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- My Reports Screen ---
class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({Key? key}) : super(key: key);

  final List<Map<String, String>> mockReports = const [
    {
      'title': 'Large Pothole on Main St',
      'status': 'Pending',
      'date': '2025-09-14',
      'category': 'Road & Infrastructure'
    },
    {
      'title': 'Broken Streetlight near Park',
      'status': 'In Progress',
      'date': '2025-09-12',
      'category': 'Streetlights'
    },
    {
      'title': 'Garbage overflow at bus stop',
      'status': 'Resolved',
      'date': '2025-09-11',
      'category': 'Waste Management'
    },
    {
      'title': 'Leaking pipe on corner',
      'status': 'Pending',
      'date': '2025-09-15',
      'category': 'Sewage & Water'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Reports')),
      body: ListView.builder(
        itemCount: mockReports.length,
        itemBuilder: (context, index) {
          final report = mockReports[index];
          final status = report['status']!;
          final categoryName = report['category']!;

          final category = reportCategories.firstWhere(
              (c) => c.name == categoryName,
              orElse: () => reportCategories.last // Fallback to 'Other'
              );

          Color statusColor;
          switch (status) {
            case 'Resolved':
              statusColor = Colors.green;
              break;
            case 'In Progress':
              statusColor = Colors.orange;
              break;
            default: // Pending
              statusColor = Colors.red;
          }
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              leading: Icon(category.icon,
                  color: Theme.of(context).primaryColor, size: 36),
              title: Text(report['title']!),
              subtitle: Text(
                  'Category: $categoryName\nReported on: ${report['date']}'),
              isThreeLine: true,
              trailing: Chip(
                label: Text(
                  status,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
                backgroundColor: statusColor,
              ),
            ),
          );
        },
      ),
    );
  }
}
