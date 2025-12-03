import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/location_provider.dart';
import '../providers/sync_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showMessage('Passwords do not match', isError: true);
      return;
    }

    if (_newPasswordController.text.length < 6) {
      _showMessage('Password must be at least 6 characters', isError: true);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    bool success = await authProvider.changePassword(
      _currentPasswordController.text,
      _newPasswordController.text,
    );

    if (success) {
      _showMessage('Password changed successfully');
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    } else {
      _showMessage(
        authProvider.errorMessage ?? 'Failed to change password',
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _currentPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Current Password',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _newPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New Password',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _changePassword();
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildProfileHeader(),
            Divider(height: 1),
            _buildInfoSection(),
            Divider(height: 1),
            _buildTrackingSection(),
            Divider(height: 1),
            _buildSyncSection(),
            Divider(height: 1),
            _buildSettingsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final employee = authProvider.currentEmployee;

        return Container(
          padding: const EdgeInsets.all(24.0),
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          child: Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    employee?.name.substring(0, 1).toUpperCase() ?? 'E',
                    style: TextStyle(
                      fontSize: 40,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  employee?.name ?? 'Employee',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  employee?.email ?? '',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 8),
                Chip(
                  label: Text(
                    employee?.role.toUpperCase() ?? 'EMPLOYEE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoSection() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final employee = authProvider.currentEmployee;

        return Column(
          children: [
            _buildListTile(
              icon: Icons.badge,
              title: 'Employee ID',
              subtitle: employee?.id.toString() ?? 'N/A',
            ),
            _buildListTile(
              icon: Icons.phone,
              title: 'Phone',
              subtitle: employee?.phone ?? 'Not provided',
            ),
            _buildListTile(
              icon: Icons.work,
              title: 'Role',
              subtitle: employee?.role.toUpperCase() ?? 'N/A',
            ),
          ],
        );
      },
    );
  }

  Widget _buildTrackingSection() {
    return Consumer<LocationProvider>(
      builder: (context, locationProvider, _) {
        return Column(
          children: [
            ListTile(
              title: Text(
                'Location Tracking',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ),
            _buildListTile(
              icon: Icons.gps_fixed,
              title: 'GPS Status',
              subtitle: locationProvider.isTracking ? 'Active' : 'Inactive',
              trailing: Icon(
                locationProvider.isTracking ? Icons.check_circle : Icons.cancel,
                color: locationProvider.isTracking ? Colors.green : Colors.red,
              ),
            ),
            _buildListTile(
              icon: Icons.location_on,
              title: 'Background Tracking',
              subtitle: locationProvider.backgroundTrackingEnabled
                  ? 'Enabled'
                  : 'Disabled',
              trailing: Icon(
                locationProvider.backgroundTrackingEnabled
                    ? Icons.check_circle
                    : Icons.cancel,
                color: locationProvider.backgroundTrackingEnabled
                    ? Colors.green
                    : Colors.red,
              ),
            ),
            if (locationProvider.currentPosition != null)
              _buildListTile(
                icon: Icons.my_location,
                title: 'Current Location',
                subtitle:
                    '${locationProvider.currentLatitude!.toStringAsFixed(6)}, ${locationProvider.currentLongitude!.toStringAsFixed(6)}',
              ),
            if (locationProvider.currentAccuracy != null)
              _buildListTile(
                icon: Icons.accuracy,
                title: 'Accuracy',
                subtitle: '${locationProvider.currentAccuracy!.toStringAsFixed(1)}m',
              ),
          ],
        );
      },
    );
  }

  Widget _buildSyncSection() {
    return Consumer<SyncProvider>(
      builder: (context, syncProvider, _) {
        return Column(
          children: [
            ListTile(
              title: Text(
                'Data Synchronization',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ),
            _buildListTile(
              icon: syncProvider.isOnline ? Icons.cloud_done : Icons.cloud_off,
              title: 'Connection Status',
              subtitle: syncProvider.isOnline ? 'Online' : 'Offline',
              trailing: Icon(
                syncProvider.isOnline ? Icons.check_circle : Icons.cancel,
                color: syncProvider.isOnline ? Colors.green : Colors.red,
              ),
            ),
            _buildListTile(
              icon: Icons.sync,
              title: 'Pending Sync',
              subtitle: '${syncProvider.pendingSyncCount} items',
              trailing: syncProvider.hasPendingSync
                  ? IconButton(
                      icon: Icon(Icons.cloud_upload),
                      onPressed: () async {
                        await syncProvider.forceSyncNow();
                        if (mounted) {
                          _showMessage(
                            syncProvider.hasPendingSync
                                ? 'Sync in progress...'
                                : 'All data synced',
                          );
                        }
                      },
                    )
                  : null,
            ),
            if (syncProvider.lastSyncTime != null)
              _buildListTile(
                icon: Icons.access_time,
                title: 'Last Sync',
                subtitle: syncProvider.getSyncStatusMessage(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSettingsSection() {
    return Column(
      children: [
        ListTile(
          title: Text(
            'Settings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ),
        ListTile(
          leading: Icon(Icons.lock),
          title: Text('Change Password'),
          trailing: Icon(Icons.chevron_right),
          onTap: _showChangePasswordDialog,
        ),
        ListTile(
          leading: Icon(Icons.location_searching),
          title: Text('Location Permissions'),
          trailing: Icon(Icons.chevron_right),
          onTap: () {
            context.read<LocationProvider>().openAppSettings();
          },
        ),
        ListTile(
          leading: Icon(Icons.delete_outline),
          title: Text('Clear Offline Data'),
          trailing: Icon(Icons.chevron_right),
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Clear Offline Data'),
                content: Text(
                  'This will delete all offline data including unsync GPS logs and shop visits. Continue?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text('Clear', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );

            if (confirmed == true && mounted) {
              await context.read<SyncProvider>().clearOfflineData();
              _showMessage('Offline data cleared');
            }
          },
        ),
        Divider(height: 1),
        ListTile(
          title: Text('App Version'),
          subtitle: Text('1.0.0'),
          leading: Icon(Icons.info_outline),
        ),
      ],
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing,
    );
  }
}
