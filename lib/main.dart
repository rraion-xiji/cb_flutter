import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _workerBaseUrl = 'https://r-cb.rraionrraion.workers.dev';
const _serviceUuid = '000000ff-0000-1000-8000-00805f9b34fb';
const _characteristicUuid = '0000ff01-0000-1000-8000-00805f9b34fb';
const _inputTextStyle = TextStyle(color: Color(0xFF14110F));

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PortalApp());
}

class PortalApp extends StatefulWidget {
  const PortalApp({super.key});

  @override
  State<PortalApp> createState() => _PortalAppState();
}

class _PortalAppState extends State<PortalApp> {
  late final PortalController controller;

  @override
  void initState() {
    super.initState();
    controller = PortalController()..initialize();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'CB Lock Portal',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(),
          home: controller.initialized
              ? PortalShell(controller: controller)
              : const SplashScreen(),
        );
      },
    );
  }

  ThemeData _buildTheme() {
    const cream = Color(0xFFF3EFE7);
    const shell = Color(0xFF121212);
    const accent = Color(0xFF4A3418);
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF080808),
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        surface: shell,
      ),
      textTheme: Typography.whiteMountainView.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      cardTheme: const CardThemeData(
        color: cream,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(color: Color(0xFF5D5143)),
        floatingLabelStyle: const TextStyle(color: Color(0xFF4A3418)),
        hintStyle: const TextStyle(color: Color(0xFF8A7A68)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFDBD0C1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFDBD0C1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF4A3418), width: 1.4),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xFF4A3418),
        selectionColor: Color(0x335C4120),
        selectionHandleColor: Color(0xFF4A3418),
      ),
    );
  }
}

class PortalShell extends StatefulWidget {
  const PortalShell({super.key, required this.controller});

  final PortalController controller;

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final loggedIn = controller.currentUser != null;
    if (!loggedIn) {
      return AuthScreen(controller: controller);
    }

    final pages = [
      DashboardScreen(controller: controller),
      PlanetScreen(controller: controller),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(controller.appBarTitle),
        actions: [
          IconButton(
            onPressed: controller.busy ? null : controller.logout,
            icon: const Icon(Icons.logout),
            tooltip: '退出登录',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: pages[controller.currentTab],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: controller.currentTab,
        onDestinationSelected: controller.setTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: '工作台',
          ),
          NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub),
            label: '关系图',
          ),
        ],
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.controller});

  final PortalController controller;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final loginAccountController = TextEditingController();
  final loginPasswordController = TextEditingController();
  final registerAccountController = TextEditingController();
  final registerPasswordController = TextEditingController();
  final registerDomController = TextEditingController();
  final registerSubController = TextEditingController();
  var mode = AuthMode.login;

  @override
  void dispose() {
    loginAccountController.dispose();
    loginPasswordController.dispose();
    registerAccountController.dispose();
    registerPasswordController.dispose();
    registerDomController.dispose();
    registerSubController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('CB Lock Portal'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '账号入口',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: const Color(0xFF14110F),
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '先登录或注册。应用已固定使用 Cloudflare Worker：https://r-cb.rraionrraion.workers.dev',
                      style: TextStyle(color: Color(0xFF76695A), height: 1.6),
                    ),
                    const SizedBox(height: 20),
                    SegmentedButton<AuthMode>(
                      segments: const [
                        ButtonSegment(value: AuthMode.login, label: Text('登录')),
                        ButtonSegment(
                          value: AuthMode.register,
                          label: Text('注册'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (value) {
                        setState(() {
                          mode = value.first;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    if (mode == AuthMode.login) ...[
                      TextField(
                        controller: loginAccountController,
                        style: _inputTextStyle,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: '账号'),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: loginPasswordController,
                        style: _inputTextStyle,
                        obscureText: true,
                        onSubmitted: (_) => _submitLogin(),
                        decoration: const InputDecoration(labelText: '密码'),
                      ),
                    ] else ...[
                      TextField(
                        controller: registerAccountController,
                        style: _inputTextStyle,
                        decoration: const InputDecoration(labelText: '账号'),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: registerPasswordController,
                        style: _inputTextStyle,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: '密码'),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: registerDomController,
                        style: _inputTextStyle,
                        decoration: const InputDecoration(
                          labelText: 'DOM 绑定账号',
                          hintText: '可留空',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: registerSubController,
                        style: _inputTextStyle,
                        decoration: const InputDecoration(
                          labelText: 'SUB 绑定账号',
                          hintText: '可留空',
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: controller.busy
                            ? null
                            : mode == AuthMode.login
                            ? _submitLogin
                            : _submitRegister,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF111111),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(
                          controller.busy
                              ? '处理中...'
                              : mode == AuthMode.login
                              ? '登录'
                              : '注册并登录',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    StatusBanner(
                      message: controller.statusMessage.isEmpty
                          ? '未登录'
                          : controller.statusMessage,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitLogin() async {
    await widget.controller.login(
      account: loginAccountController.text,
      password: loginPasswordController.text,
    );
  }

  Future<void> _submitRegister() async {
    await widget.controller.register(
      account: registerAccountController.text,
      password: registerPasswordController.text,
      dom: registerDomController.text,
      sub: registerSubController.text,
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.controller});

  final PortalController controller;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool showSettings = false;
  late final TextEditingController domController;
  late final TextEditingController subController;

  @override
  void initState() {
    super.initState();
    final user = widget.controller.currentUser;
    domController = TextEditingController(text: user?.dom ?? '');
    subController = TextEditingController(text: user?.sub ?? '');
    _triggerAutoBluetoothReconnect();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final user = widget.controller.currentUser;
    if (user != null) {
      domController.text = user.dom;
      subController.text = user.sub;
    }
    _triggerAutoBluetoothReconnect();
  }

  @override
  void dispose() {
    domController.dispose();
    subController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final user = controller.currentUser!;
    final role = user.role;
    final dashboardStatus = _dashboardStatusMessage(controller);
    return RefreshIndicator(
      onRefresh: controller.refreshDashboard,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileCard(
                    user: user,
                    subtitle: '',
                    onToggleSettings: () =>
                        setState(() => showSettings = !showSettings),
                    onDeleteAccount: controller.busy
                        ? null
                        : () => _confirmDelete(context),
                    settingsExpanded: showSettings,
                  ),
                  const SizedBox(height: 16),
                  if (showSettings)
                    SettingsCard(
                      domController: domController,
                      subController: subController,
                      suggestions: controller.accountSuggestions,
                      onSave: controller.busy
                          ? null
                          : () => controller.updateProfile(
                              dom: domController.text,
                              sub: subController.text,
                            ),
                    ),
                  if (showSettings) const SizedBox(height: 16),
                  if (dashboardStatus != null) ...[
                    StatusBanner(message: dashboardStatus),
                    const SizedBox(height: 16),
                  ],
                  if (role == UserRole.dom)
                    DomWorkbench(controller: controller)
                  else if (role == UserRole.sub)
                    SubWorkbench(controller: controller)
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          role == UserRole.invalid
                              ? '当前账号同时设置了 DOM 和 SUB，关系冲突。先在设置里修正。'
                              : '当前账号还没有绑定关系。先在设置里填 DOM 或 SUB 账号。',
                          style: const TextStyle(
                            color: Color(0xFF14110F),
                            height: 1.6,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _dashboardStatusMessage(PortalController controller) {
    final message = controller.statusMessage.trim();
    if (message.isEmpty || message == '未登录') {
      return null;
    }
    return message;
  }

  void _triggerAutoBluetoothReconnect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      widget.controller.maybeAutoReconnectBluetooth();
    });
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('删除当前账号？'),
            content: const Text('账号、状态、会话和绑定关系会一起删除。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
    if (confirmed) {
      await widget.controller.deleteAccount();
    }
  }
}

class DomWorkbench extends StatefulWidget {
  const DomWorkbench({super.key, required this.controller});

  final PortalController controller;

  @override
  State<DomWorkbench> createState() => _DomWorkbenchState();
}

class _DomWorkbenchState extends State<DomWorkbench> {
  late final TextEditingController messageController;
  late final FocusNode messageFocusNode;
  DateTime? selectedUnlockTime;
  bool hasLocalUnlockDraft = false;

  @override
  void initState() {
    super.initState();
    messageController = TextEditingController();
    messageFocusNode = FocusNode();
    _syncFromState();
  }

  @override
  void didUpdateWidget(covariant DomWorkbench oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFromState();
  }

  void _syncFromState() {
    final state = widget.controller.activeState;
    if (state == null) {
      return;
    }
    if (!messageFocusNode.hasFocus) {
      messageController.text = state.domMessage;
    }
    if (hasLocalUnlockDraft) {
      return;
    }
    selectedUnlockTime = state.unlockTime;
  }

  @override
  void dispose() {
    messageController.dispose();
    messageFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final state = controller.activeState;
    if (state == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final subject = state.user.account;
    final canSendToSub = state.deviceOnline && !controller.busy;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusIconPill(
                  icon: state.deviceOnline
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  active: state.deviceOnline,
                ),
                StatusIconPill(
                  icon: state.locked ? Icons.lock : Icons.lock_open,
                  active: !state.locked,
                ),
                StatePill(label: 'SUB', value: subject),
              ],
            ),
            const SizedBox(height: 16),
            CompactCountdownCard(state: state, idleLabel: '等待设置时间'),
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.64),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD8CCBD)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '自动开锁',
                            style: TextStyle(
                              color: Color(0xFF6A5139),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            selectedUnlockTime == null
                                ? '未设置'
                                : formatDateTime(selectedUnlockTime!),
                            style: const TextStyle(
                              color: Color(0xFF14110F),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _pickUnlockTime,
                      icon: const Icon(Icons.schedule_outlined),
                      label: const Text('设置'),
                    ),
                    if (selectedUnlockTime != null) ...[
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        onPressed: () => setState(() {
                          selectedUnlockTime = null;
                          hasLocalUnlockDraft = true;
                        }),
                        icon: const Icon(Icons.close),
                        tooltip: '清空时间',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              focusNode: messageFocusNode,
              style: _inputTextStyle,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: '留言'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: canSendToSub ? _sendMessage : null,
                child: const Text('发送留言'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: canSendToSub ? _sendUnlockTime : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF111111),
                    ),
                    child: const Text('应用'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canSendToSub ? controller.unlockNow : null,
                    icon: const Icon(Icons.lock_open),
                    label: const Text('立即开锁'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickUnlockTime() async {
    final now = DateTime.now();
    final initialDate = selectedUnlockTime ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (time == null) {
      return;
    }
    setState(() {
      selectedUnlockTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      hasLocalUnlockDraft = true;
    });
  }

  Future<void> _sendUnlockTime() async {
    await widget.controller.applyDomPolicy(unlockAt: selectedUnlockTime);
    if (!mounted) {
      return;
    }
    setState(() {
      selectedUnlockTime = widget.controller.activeState?.unlockTime;
      hasLocalUnlockDraft = false;
    });
  }

  Future<void> _sendMessage() async {
    await widget.controller.sendDomMessage(domMessage: messageController.text);
  }
}

class SubWorkbench extends StatelessWidget {
  const SubWorkbench({super.key, required this.controller});

  final PortalController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.activeState;
    if (state == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final domName = controller.currentUser?.dom.trim() ?? '';
    final bluetoothStatus = _bluetoothStatusMessage(
      controller.bluetoothMessage,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusIconPill(
                  icon: state.deviceOnline
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  active: state.deviceOnline,
                ),
                StatusIconPill(
                  icon: state.locked ? Icons.lock : Icons.lock_open,
                  active: !state.locked,
                ),
                if (domName.isNotEmpty) StatePill(label: 'DOM', value: domName),
              ],
            ),
            const SizedBox(height: 16),
            _CompactBluetoothPanel(controller: controller),
            const SizedBox(height: 16),
            CompactCountdownCard(state: state, idleLabel: '等待设置时间'),
            if (state.domMessage.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              MessageCard(message: state.domMessage.trim()),
            ],
            if (bluetoothStatus != null) ...[
              const SizedBox(height: 16),
              StatusBanner(message: bluetoothStatus),
            ],
          ],
        ),
      ),
    );
  }

  String? _bluetoothStatusMessage(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty || trimmed == '尚未选择蓝牙设备。') {
      return null;
    }
    return trimmed;
  }
}

class PlanetScreen extends StatefulWidget {
  const PlanetScreen({super.key, required this.controller});

  final PortalController controller;

  @override
  State<PlanetScreen> createState() => _PlanetScreenState();
}

// ignore: unused_element
class _BluetoothPanel extends StatelessWidget {
  const _BluetoothPanel({required this.controller});

  final PortalController controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8CCBD)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD8CCBD)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '扫描结果',
                      style: TextStyle(
                        color: Color(0xFF76695A),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<DiscoveredDevice>(
                        isExpanded: true,
                        value: controller.selectedBleDevice,
                        dropdownColor: const Color(0xFFFFFBF6),
                        iconEnabledColor: const Color(0xFF4A3418),
                        borderRadius: BorderRadius.circular(18),
                        hint: const Text(
                          '先扫描蓝牙设备',
                          style: TextStyle(
                            color: Color(0xFF8A7A68),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        items: controller.scanDevices
                            .map(
                              (device) => DropdownMenuItem(
                                value: device,
                                child: Text(
                                  controller.deviceLabel(device),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF14110F),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: controller.scanDevices.isEmpty
                            ? null
                            : controller.selectBleDevice,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.tonalIcon(
                  onPressed: controller.scanning
                      ? null
                      : controller.scanBluetooth,
                  icon: controller.scanning
                      ? const SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bluetooth_searching),
                  label: Text(controller.scanning ? '扫描中...' : '扫描蓝牙'),
                ),
                FilledButton.icon(
                  onPressed:
                      controller.selectedBleDevice == null || controller.busy
                      ? null
                      : () => controller.connectBluetooth(
                          controller.selectedBleDevice!,
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF111111),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.bluetooth_connected),
                  label: const Text('连接蓝牙'),
                ),
                OutlinedButton(
                  onPressed: controller.connectedBleDevice == null
                      ? null
                      : controller.disconnectBluetooth,
                  child: const Text('断开蓝牙'),
                ),
              ],
            ),
            if (controller.connectedBleDevice != null) ...[
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD8CCBD)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Text(
                    '已连接设备：${controller.deviceLabel(controller.connectedBleDevice!)}',
                    style: const TextStyle(
                      color: Color(0xFF76695A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactBluetoothPanel extends StatelessWidget {
  const _CompactBluetoothPanel({required this.controller});

  final PortalController controller;

  @override
  Widget build(BuildContext context) {
    final connectedLabel = controller.connectedBleDevice == null
        ? null
        : controller.deviceLabel(controller.connectedBleDevice!);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8CCBD)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.bluetooth, size: 18, color: Color(0xFF4A3418)),
                const SizedBox(width: 8),
                const Text(
                  '蓝牙',
                  style: TextStyle(
                    color: Color(0xFF4A3418),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                if (connectedLabel != null)
                  Flexible(
                    child: Text(
                      connectedLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: Color(0xFF76695A),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD8CCBD)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '设备',
                      style: TextStyle(
                        color: Color(0xFF76695A),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<DiscoveredDevice>(
                        isExpanded: true,
                        value: controller.selectedBleDevice,
                        dropdownColor: const Color(0xFFFFFBF6),
                        iconEnabledColor: const Color(0xFF4A3418),
                        borderRadius: BorderRadius.circular(18),
                        hint: const Text(
                          '先扫描蓝牙设备',
                          style: TextStyle(
                            color: Color(0xFF8A7A68),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        items: controller.scanDevices
                            .map(
                              (device) => DropdownMenuItem(
                                value: device,
                                child: Text(
                                  controller.deviceLabel(device),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF14110F),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: controller.scanDevices.isEmpty
                            ? null
                            : controller.selectBleDevice,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: controller.scanning
                        ? null
                        : controller.scanBluetooth,
                    icon: controller.scanning
                        ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bluetooth_searching),
                    label: Text(controller.scanning ? '扫描中..' : '扫描'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        controller.selectedBleDevice == null || controller.busy
                        ? null
                        : () => controller.connectBluetooth(
                            controller.selectedBleDevice!,
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF111111),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.bluetooth_connected),
                    label: const Text('连接'),
                  ),
                ),
              ],
            ),
            if (controller.connectedBleDevice != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: controller.disconnectBluetooth,
                  icon: const Icon(Icons.link_off),
                  label: const Text('断开'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlanetScreenState extends State<PlanetScreen> {
  GraphData? graph;
  bool loading = true;
  String error = '';
  final transformationController = TransformationController();
  final Map<String, Offset> positions = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final next = await widget.controller.loadPlanet();
      if (!mounted) {
        return;
      }
      setState(() {
        graph = next;
        loading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        '小狗星球',
                        style: TextStyle(
                          color: Color(0xFF14110F),
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '仅显示 DOM 指向 SUB 的单向关系。可双指缩放、拖动画布，也可拖动节点重新排布。',
                        style: TextStyle(color: Color(0xFF76695A), height: 1.6),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                  color: const Color(0xFF14110F),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: const Color(0xFF111111),
                ),
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : error.isNotEmpty
                    ? Center(
                        child: Text(
                          error,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = math.max(constraints.maxWidth, 960.0);
                          final height = math.max(constraints.maxHeight, 720.0);
                          _ensurePositions(width, height);
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: InteractiveViewer(
                              transformationController:
                                  transformationController,
                              constrained: false,
                              minScale: 0.4,
                              maxScale: 2.4,
                              child: SizedBox(
                                width: width,
                                height: height,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: GraphPainter(
                                          graph: graph!,
                                          positions: positions,
                                        ),
                                      ),
                                    ),
                                    ...graph!.nodes.map((node) {
                                      final offset = positions[node.id]!;
                                      return Positioned(
                                        left: offset.dx - 48,
                                        top: offset.dy - 48,
                                        child: GestureDetector(
                                          onPanUpdate: (details) {
                                            setState(() {
                                              positions[node.id] =
                                                  positions[node.id]! +
                                                  details.delta;
                                            });
                                          },
                                          child: GraphNodeChip(node: node),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _ensurePositions(double width, double height) {
    final nodes = graph?.nodes ?? const <GraphNode>[];
    if (nodes.isEmpty) {
      return;
    }
    if (positions.length == nodes.length) {
      return;
    }
    positions.clear();
    final center = Offset(width / 2, height / 2);
    final radius = math.min(width, height) * 0.28;
    for (var i = 0; i < nodes.length; i++) {
      final angle = (math.pi * 2 * i) / nodes.length;
      final wobble = (i % 3) * 26.0;
      positions[nodes[i].id] = Offset(
        center.dx + math.cos(angle) * (radius + wobble),
        center.dy + math.sin(angle) * (radius - wobble * 0.4),
      );
    }
  }
}

class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.domController,
    required this.subController,
    required this.suggestions,
    required this.onSave,
  });

  final TextEditingController domController;
  final TextEditingController subController;
  final List<String> suggestions;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '修改 DOM / SUB 绑定',
              style: TextStyle(
                color: Color(0xFF14110F),
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '这里填写的账号必须已经存在。留空表示取消绑定。',
              style: TextStyle(color: Color(0xFF76695A), height: 1.6),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: domController,
              style: _inputTextStyle,
              decoration: const InputDecoration(labelText: 'DOM'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: subController,
              style: _inputTextStyle,
              decoration: const InputDecoration(labelText: 'SUB'),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: suggestions
                    .map(
                      (account) => ActionChip(
                        label: Text(account),
                        onPressed: () {
                          if (domController.text.isEmpty) {
                            domController.text = account;
                          } else {
                            subController.text = account;
                          }
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onSave,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF111111),
                foregroundColor: Colors.white,
              ),
              child: const Text('保存关系'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.user,
    required this.subtitle,
    required this.onToggleSettings,
    required this.onDeleteAccount,
    required this.settingsExpanded,
  });

  final UserProfile user;
  final String subtitle;
  final VoidCallback onToggleSettings;
  final VoidCallback? onDeleteAccount;
  final bool settingsExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 720;
            final infoSection = Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.account,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF14110F),
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF76695A),
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            );

            final actions = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: onToggleSettings,
                  child: Text(settingsExpanded ? '收起设置' : '设置'),
                ),
                OutlinedButton(
                  onPressed: onDeleteAccount,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB11F3B),
                  ),
                  child: const Text('注销账号'),
                ),
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: const Color(0xFF111111),
                        child: Text(
                          roleSymbol(user.role),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      infoSection,
                    ],
                  ),
                  const SizedBox(height: 16),
                  actions,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFF111111),
                  child: Text(
                    roleSymbol(user.role),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                infoSection,
                const SizedBox(width: 12),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class CountdownCard extends StatelessWidget {
  const CountdownCard({
    super.key,
    required this.state,
    required this.idleLabel,
  });

  final LockViewState state;
  final String idleLabel;

  @override
  Widget build(BuildContext context) {
    final parts = parseRemainingTime(state.remainingTime);
    final totalMs = state.totalDurationMs;
    final hoursBase = totalMs == null
        ? 1
        : math.max(1, (totalMs / 3600000).ceil());
    final hours = parts?.$1 ?? '--';
    final minutes = parts?.$2 ?? '--';
    final seconds = parts?.$3 ?? '--';
    final note = totalMs == null
        ? idleLabel
        : state.remainingTime == '00:00:00'
        ? '开锁时间已到，倒计时完成。'
        : '距离自动开锁还有 ${state.remainingTime}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8CCBD)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                RingMeter(
                  label: 'Hours',
                  value: hours,
                  progress: parts == null
                      ? 0
                      : (int.parse(hours) / hoursBase).clamp(0, 1),
                ),
                RingMeter(
                  label: 'Minutes',
                  value: minutes,
                  progress: parts == null
                      ? 0
                      : (int.parse(minutes) / 59).clamp(0, 1),
                ),
                RingMeter(
                  label: 'Seconds',
                  value: seconds,
                  progress: parts == null
                      ? 0
                      : (int.parse(seconds) / 59).clamp(0, 1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              note,
              style: const TextStyle(
                color: Color(0xFF6A5139),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CompactCountdownCard extends StatelessWidget {
  const CompactCountdownCard({
    super.key,
    required this.state,
    required this.idleLabel,
  });

  final LockViewState state;
  final String idleLabel;

  @override
  Widget build(BuildContext context) {
    final remaining = state.remainingTime == '--:--:--'
        ? '--:--:--'
        : state.remainingTime;
    final note = state.totalDurationMs == null
        ? idleLabel
        : state.remainingTime == '00:00:00'
        ? '已到开锁时间'
        : '自动开锁剩余';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8CCBD)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note,
                    style: const TextStyle(
                      color: Color(0xFF6A5139),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    remaining,
                    style: const TextStyle(
                      color: Color(0xFF14110F),
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: state.locked
                    ? const Color(0x1414110F)
                    : const Color(0x221D8B57),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                state.locked ? Icons.lock_outline : Icons.lock_open,
                color: state.locked
                    ? const Color(0xFF14110F)
                    : const Color(0xFF1D8B57),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RingMeter extends StatelessWidget {
  const RingMeter({
    super.key,
    required this.label,
    required this.value,
    required this.progress,
  });

  final String label;
  final String value;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 92,
          height: 92,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                backgroundColor: const Color(0x2214110F),
                color: const Color(0xFF111111),
              ),
              Center(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF14110F),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF6A5139),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFFF8F3EC),
        border: Border.all(color: const Color(0xFFE3D6C7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          message,
          style: const TextStyle(color: Color(0xFF76695A), height: 1.6),
        ),
      ),
    );
  }
}

class MessageCard extends StatelessWidget {
  const MessageCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE3D6C7)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.chat_bubble_outline, color: Color(0xFF76695A)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Color(0xFF14110F),
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatePill extends StatelessWidget {
  const StatePill({
    super.key,
    required this.label,
    required this.value,
    this.active = false,
  });

  final String label;
  final String value;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active
            ? const Color(0x221D8B57)
            : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? const Color(0x551D8B57) : const Color(0xFFD9CCBB),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(
          '$label: $value',
          style: TextStyle(
            color: active ? const Color(0xFF1D8B57) : const Color(0xFF76695A),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class StatusIconPill extends StatelessWidget {
  const StatusIconPill({super.key, required this.icon, required this.active});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final foreground = active
        ? const Color(0xFF1D8B57)
        : const Color(0xFF76695A);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active
            ? const Color(0x221D8B57)
            : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? const Color(0x551D8B57) : const Color(0xFFD9CCBB),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Icon(icon, size: 20, color: foreground),
      ),
    );
  }
}

class GraphNodeChip extends StatelessWidget {
  const GraphNodeChip({super.key, required this.node});

  final GraphNode node;

  @override
  Widget build(BuildContext context) {
    final isDom = node.sub.isNotEmpty;
    final relation = isDom
        ? 'SUB: ${node.sub}'
        : node.dom.isNotEmpty
        ? 'DOM: ${node.dom}'
        : '未绑定';
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFF4EBDD),
          border: Border.all(
            color: isDom ? const Color(0xFFD9A84D) : Colors.white,
            width: 3,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x55000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Tooltip(
          message: '${node.label}\n$relation',
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                node.label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF14110F),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GraphPainter extends CustomPainter {
  GraphPainter({required this.graph, required this.positions});

  final GraphData graph;
  final Map<String, Offset> positions;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFFD9A84D)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    for (final link in graph.links) {
      final source = positions[link.source];
      final target = positions[link.target];
      if (source == null || target == null) {
        continue;
      }
      final direction = target - source;
      final length = direction.distance;
      if (length <= 0) {
        continue;
      }
      final unit = direction / length;
      final start = source + unit * 48;
      final end = target - unit * 48;
      canvas.drawLine(start, end, linePaint);
      final arrowBase = end - unit * 18;
      final normal = Offset(-unit.dy, unit.dx);
      final p1 = arrowBase + normal * 8;
      final p2 = arrowBase - normal * 8;
      final path = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFD9A84D));
    }
  }

  @override
  bool shouldRepaint(covariant GraphPainter oldDelegate) {
    return true;
  }
}

class PortalController extends ChangeNotifier with WidgetsBindingObserver {
  PortalController();

  static const _tokenKey = 'portal_session_token';
  static const _preferredBleDeviceIdKey = 'preferred_ble_device_id';

  final FlutterReactiveBle _ble = FlutterReactiveBle();
  final http.Client _client = http.Client();
  SharedPreferences? _prefs;
  Timer? _pollTimer;
  Timer? _bluetoothPushTimer;
  StreamSubscription<DiscoveredDevice>? _scanSubscription;
  StreamSubscription<ConnectionStateUpdate>? _connectionSubscription;

  bool initialized = false;
  bool busy = false;
  bool scanning = false;
  int currentTab = 0;
  String statusMessage = '未登录';
  String bluetoothMessage = '尚未选择蓝牙设备。';
  String baseUrl = _workerBaseUrl;
  String? _sessionToken;
  String? _preferredBleDeviceId;
  UserProfile? currentUser;
  List<UserProfile> users = const [];
  LockViewState? activeState;
  List<DiscoveredDevice> scanDevices = const [];
  String? _selectedBleDeviceId;
  DiscoveredDevice? connectedBleDevice;
  QualifiedCharacteristic? _connectedCharacteristic;

  String get appBarTitle {
    final user = currentUser;
    if (user == null) {
      return 'CB Lock Portal';
    }
    return switch (user.role) {
      UserRole.dom => 'DOM 控制台',
      UserRole.sub => 'SUB 查看台',
      UserRole.invalid => '关系错误',
      UserRole.unbound => '控制台',
    };
  }

  String get profileSubtitle {
    final user = currentUser;
    if (user == null) {
      return '';
    }
    return switch (user.role) {
      UserRole.dom => '当前角色：DOM，绑定 SUB：${user.sub}',
      UserRole.sub => '当前角色：SUB，绑定 DOM：${user.dom}',
      UserRole.invalid => '当前账号同时设置了 DOM 和 SUB，请先修正。',
      UserRole.unbound => '当前账号还没有绑定 DOM / SUB 关系。',
    };
  }

  List<String> get accountSuggestions {
    final self = currentUser?.account;
    return users
        .where((user) => user.account != self)
        .map((user) => user.account)
        .toList(growable: false);
  }

  String deviceLabel(DiscoveredDevice device) => _deviceLabel(device);

  DiscoveredDevice? get selectedBleDevice {
    final selectedId = _selectedBleDeviceId;
    if (selectedId == null) {
      return null;
    }
    for (final device in scanDevices) {
      if (device.id == selectedId) {
        return device;
      }
    }
    return null;
  }

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    _prefs = await SharedPreferences.getInstance();
    _sessionToken = _prefs?.getString(_tokenKey);
    _preferredBleDeviceId = _prefs?.getString(_preferredBleDeviceIdKey);
    if (_sessionToken != null) {
      await refreshDashboard(silent: true);
    }
    initialized = true;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (currentUser?.role != UserRole.sub) {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      if (connectedBleDevice != null) {
        unawaited(updateDeviceStatus(true));
      } else {
        maybeAutoReconnectBluetooth();
      }
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(updateDeviceStatus(false));
    }
  }

  void setTab(int index) {
    currentTab = index;
    notifyListeners();
    if (index == 0) {
      maybeAutoReconnectBluetooth();
    }
  }

  Future<void> login({
    required String account,
    required String password,
  }) async {
    await _runBusy(() async {
      final payload = await _request(
        '/api/login',
        method: 'POST',
        body: {'account': account, 'password': password},
      );
      await _saveSession(payload['token'] as String?);
      statusMessage = '登录成功：${account.trim()}';
      await refreshDashboard(silent: true);
    });
  }

  Future<void> register({
    required String account,
    required String password,
    required String dom,
    required String sub,
  }) async {
    await _runBusy(() async {
      final payload = await _request(
        '/api/register',
        method: 'POST',
        body: {
          'account': account,
          'password': password,
          'dom': dom,
          'sub': sub,
        },
      );
      await _saveSession(payload['token'] as String?);
      statusMessage = '注册并登录成功：${account.trim()}';
      await refreshDashboard(silent: true);
    });
  }

  Future<void> logout() async {
    await _runBusy(() async {
      try {
        await _request('/api/logout', method: 'POST', requiresAuth: true);
      } catch (_) {}
      await _clearSession();
      statusMessage = '已退出登录';
    });
  }

  Future<void> deleteAccount() async {
    await _runBusy(() async {
      await _request('/api/account', method: 'DELETE', requiresAuth: true);
      await _clearSession();
      statusMessage = '账号已删除';
    });
  }

  Future<void> updateProfile({required String dom, required String sub}) async {
    await _runBusy(() async {
      await _request(
        '/api/account/profile',
        method: 'PATCH',
        requiresAuth: true,
        body: {'dom': dom, 'sub': sub},
      );
      statusMessage = '绑定关系已保存';
      await refreshDashboard(silent: true);
    });
  }

  Future<void> refreshDashboard({bool silent = false}) async {
    try {
      final mePayload = await _request('/api/me', requiresAuth: true);
      final usersPayload = await _request('/api/users', requiresAuth: true);
      currentUser = UserProfile.fromJson(
        mePayload['user'] as Map<String, dynamic>,
      );
      users = ((usersPayload['users'] as List<dynamic>? ?? const []))
          .map((item) => UserProfile.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
      await refreshWorkbenchState(silent: true);
      _restartPolling();
      if (!silent) {
        statusMessage = '已同步账号状态：${currentUser?.account ?? ''}';
      }
      notifyListeners();
    } on PortalException catch (error) {
      if (error.statusCode == 401) {
        await _clearSession();
        statusMessage = '登录已失效，请重新登录。';
      } else {
        statusMessage = error.message;
      }
      notifyListeners();
    }
  }

  Future<void> refreshWorkbenchState({bool silent = false}) async {
    final user = currentUser;
    if (user == null) {
      activeState = null;
      notifyListeners();
      return;
    }
    final mode = switch (user.role) {
      UserRole.dom => 'dom_control',
      UserRole.sub => 'sub_view',
      UserRole.invalid || UserRole.unbound => '',
    };
    if (mode.isEmpty) {
      activeState = null;
      notifyListeners();
      return;
    }
    try {
      final previousState = activeState;
      final payload = await _request(
        '/api/state?mode=$mode',
        requiresAuth: true,
      );
      activeState = LockViewState.fromJson(payload);
      if (user.role == UserRole.sub &&
          _connectedCharacteristic != null &&
          _shouldPushUpdatedState(previousState, activeState!)) {
        unawaited(
          _syncDomUpdateToBluetooth(previousState!, activeState!).catchError((
            error,
          ) {
            bluetoothMessage = '钃濈墮鍚屾澶辫触锛?error';
            notifyListeners();
          }),
        );
      }
      if (!silent) {
        statusMessage = '状态已同步';
      }
      notifyListeners();
    } on PortalException catch (error) {
      if (error.statusCode == 401) {
        await _clearSession();
        statusMessage = '登录已失效，请重新登录。';
      } else if (!silent) {
        statusMessage = error.message;
      }
      notifyListeners();
    }
  }

  Future<void> applyDomPolicy({required DateTime? unlockAt}) async {
    await _runBusy(() async {
      if (unlockAt != null && !unlockAt.isAfter(DateTime.now())) {
        throw const PortalException('开锁时间必须晚于当前时间');
      }
      await _request(
        '/api/state?mode=dom_control',
        method: 'POST',
        requiresAuth: true,
        body: {
          'updateType': 'schedule',
          'locked': true,
          'unlockTime': unlockAt?.toUtc().toIso8601String(),
          'source': 'dom',
        },
      );
      statusMessage = unlockAt == null ? '策略已应用，未设置自动开锁。' : '策略已应用。';
      await refreshWorkbenchState(silent: true);
    });
  }

  Future<void> sendDomMessage({required String domMessage}) async {
    await _runBusy(() async {
      await _request(
        '/api/state?mode=dom_control',
        method: 'POST',
        requiresAuth: true,
        body: {
          'updateType': 'message',
          'domMessage': domMessage,
          'source': 'dom',
        },
      );
      statusMessage = domMessage.trim().isEmpty ? '留言已清空' : '留言已发送';
      await refreshWorkbenchState(silent: true);
    });
  }

  Future<void> unlockNow() async {
    await _runBusy(() async {
      await _request(
        '/api/state?mode=dom_control',
        method: 'POST',
        requiresAuth: true,
        body: {
          'updateType': 'schedule',
          'locked': false,
          'unlockTime': null,
          'source': 'dom',
        },
      );
      statusMessage = '已立即开锁';
      await refreshWorkbenchState(silent: true);
    });
  }

  Future<GraphData> loadPlanet() async {
    final payload = await _request('/api/planet', requiresAuth: true);
    return GraphData.fromJson(payload);
  }

  Future<void> scanBluetooth({
    Duration duration = const Duration(seconds: 10),
    bool autoConnectPreferred = false,
  }) async {
    if (currentUser?.role != UserRole.sub) {
      return;
    }
    final permissionsOk = await _ensureBluetoothPermissions();
    if (!permissionsOk) {
      bluetoothMessage = '蓝牙权限未开启，请允许扫描和连接权限后重试。';
      notifyListeners();
      return;
    }
    scanning = true;
    scanDevices = const [];
    _selectedBleDeviceId = null;
    bluetoothMessage = '正在扫描蓝牙设备...';
    notifyListeners();
    var autoConnectTriggered = false;
    final stopScanning = Completer<void>();
    final serviceFilter = [Uuid.parse(_serviceUuid)];
    try {
      await _scanSubscription?.cancel();
      final devices = <String, DiscoveredDevice>{};
      _scanSubscription = _ble
          .scanForDevices(
            withServices: serviceFilter,
            scanMode: ScanMode.lowLatency,
          )
          .listen(
            (device) {
              devices[device.id] = device;
              scanDevices = devices.values.toList(growable: false)
                ..sort((a, b) => _deviceLabel(a).compareTo(_deviceLabel(b)));
              if (_selectedBleDeviceId != null) {
                final stillExists = scanDevices.any(
                  (item) => item.id == _selectedBleDeviceId,
                );
                if (!stillExists) {
                  _selectedBleDeviceId = null;
                }
              }
              if (_selectedBleDeviceId == null && scanDevices.isNotEmpty) {
                _selectedBleDeviceId = scanDevices.first.id;
              }
              if (autoConnectPreferred &&
                  !autoConnectTriggered &&
                  _preferredBleDeviceId != null &&
                  device.id == _preferredBleDeviceId &&
                  connectedBleDevice == null) {
                autoConnectTriggered = true;
                _selectedBleDeviceId = device.id;
                bluetoothMessage = '宸插彂鐜板父鐢ㄨ澶囷紝姝ｅ湪鑷姩杩炴帴...';
                if (!stopScanning.isCompleted) {
                  stopScanning.complete();
                }
                notifyListeners();
                unawaited(connectBluetooth(device));
                return;
              }
              notifyListeners();
            },
            onError: (Object error) {
              bluetoothMessage = '扫描失败：$error';
              notifyListeners();
            },
          );
      await Future.any([Future<void>.delayed(duration), stopScanning.future]);
      await _scanSubscription?.cancel();
      bluetoothMessage = scanDevices.isEmpty ? '扫描完成，未发现设备。' : '扫描完成，请选择设备并连接。';
    } catch (error) {
      bluetoothMessage = '扫描失败：$error';
    } finally {
      scanning = false;
      notifyListeners();
    }
  }

  void selectBleDevice(DiscoveredDevice? device) {
    _selectedBleDeviceId = device?.id;
    if (device != null) {
      bluetoothMessage = '已选择设备：${_deviceLabel(device)}';
    }
    notifyListeners();
  }

  Future<void> connectBluetooth(DiscoveredDevice device) async {
    await _runBusy(() async {
      final permissionsOk = await _ensureBluetoothPermissions();
      if (!permissionsOk) {
        throw const PortalException('蓝牙权限未开启，无法连接设备。');
      }
      bluetoothMessage = '正在连接蓝牙设备...';
      notifyListeners();
      await _connectionSubscription?.cancel();
      connectedBleDevice = device;
      final serviceId = Uuid.parse(_serviceUuid);
      final characteristicId = Uuid.parse(_characteristicUuid);
      final connected = Completer<void>();
      _connectionSubscription = _ble
          .connectToDevice(
            id: device.id,
            servicesWithCharacteristicsToDiscover: {
              serviceId: [characteristicId],
            },
            connectionTimeout: const Duration(seconds: 12),
          )
          .listen(
            (update) {
              if (update.connectionState == DeviceConnectionState.connected &&
                  !connected.isCompleted) {
                connected.complete();
              }
              if (update.connectionState ==
                  DeviceConnectionState.disconnected) {
                if (!connected.isCompleted) {
                  connected.completeError(const PortalException('设备连接已断开。'));
                }
                _handleBluetoothDisconnected();
              }
            },
            onError: (Object error) {
              if (!connected.isCompleted) {
                connected.completeError(error);
              } else {
                bluetoothMessage = '蓝牙连接失败：$error';
                notifyListeners();
              }
            },
          );
      await connected.future;
      _connectedCharacteristic = QualifiedCharacteristic(
        serviceId: serviceId,
        characteristicId: characteristicId,
        deviceId: device.id,
      );
      await updateDeviceStatus(true);
      await _savePreferredBleDevice(device);
      bluetoothMessage = '已连接设备：${_deviceLabel(device)}';
      notifyListeners();
    });
  }

  Future<void> disconnectBluetooth() async {
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    await updateDeviceStatus(false);
    _handleBluetoothDisconnected();
  }

  Future<void> updateDeviceStatus(bool isOnline) async {
    if (_sessionToken == null || baseUrl.isEmpty) {
      return;
    }
    try {
      await _request(
        '/api/device-status',
        method: 'POST',
        requiresAuth: true,
        body: {'isOnline': isOnline},
      );
      if (activeState != null) {
        activeState = activeState!.copyWith(deviceOnline: isOnline);
      }
      notifyListeners();
    } catch (_) {}
  }

  void maybeAutoReconnectBluetooth() {
    return;
  }

  Future<bool> _ensureBluetoothPermissions() async {
    if (kIsWeb) {
      return false;
    }
    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      return status.isGranted;
    }
    if (!Platform.isAndroid) {
      return true;
    }

    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    return statuses.values.every(
      (status) => status.isGranted || status.isLimited,
    );
  }

  String _deviceLabel(DiscoveredDevice device) {
    if (device.name.isNotEmpty) {
      return device.name;
    }
    if (device.id.isNotEmpty) {
      return device.id;
    }
    return 'Unnamed device';
  }

  bool _shouldPushUpdatedState(LockViewState? previous, LockViewState? next) {
    if (previous == null || next == null) {
      return false;
    }
    if (next.updatedBy != 'dom') {
      return false;
    }
    return previous.updatedAt != next.updatedAt;
  }

  Future<void> _syncDomUpdateToBluetooth(
    LockViewState previous,
    LockViewState next,
  ) async {
    final scheduleChanged =
        previous.locked != next.locked ||
        previous.unlockTime != next.unlockTime;
    final messageChanged = previous.domMessage != next.domMessage;
    if (scheduleChanged) {
      await _pushBluetoothPayload({
        'type': 'schedule',
        'locked': next.locked,
        'unlockTime': next.unlockTime?.toUtc().toIso8601String() ?? '',
        'remainingTime': next.remainingTime,
      });
    }
    if (messageChanged) {
      await _pushBluetoothPayload({
        'type': 'message',
        'domMessage': next.domMessage,
      });
    }
  }

  Future<void> _pushBluetoothPayload(Map<String, dynamic> payload) async {
    final characteristic = _connectedCharacteristic;
    final state = activeState;
    if (characteristic == null || state == null) {
      return;
    }
    final encoded = utf8.encode(
      jsonEncode({
        'account': state.user.account,
        'dom': state.user.dom,
        'sub': state.user.sub,
        'source': 'dom',
        'sentAt': DateTime.now().toUtc().toIso8601String(),
        ...payload,
      }),
    );
    await _ble.writeCharacteristicWithResponse(characteristic, value: encoded);
  }

  void _handleBluetoothDisconnected() {
    _bluetoothPushTimer?.cancel();
    _connectedCharacteristic = null;
    connectedBleDevice = null;
    bluetoothMessage = '蓝牙已断开';
    unawaited(updateDeviceStatus(false));
    notifyListeners();
  }

  Future<void> _saveSession(String? token) async {
    _sessionToken = token;
    if (token == null) {
      await _prefs?.remove(_tokenKey);
    } else {
      await _prefs?.setString(_tokenKey, token);
    }
  }

  Future<void> _savePreferredBleDevice(DiscoveredDevice device) async {
    _preferredBleDeviceId = device.id;
    if (_prefs == null) {
      return;
    }
    await _prefs!.setString(_preferredBleDeviceIdKey, device.id);
  }

  Future<void> _clearSession() async {
    _pollTimer?.cancel();
    _bluetoothPushTimer?.cancel();
    await _scanSubscription?.cancel();
    await _connectionSubscription?.cancel();
    await _saveSession(null);
    currentUser = null;
    users = const [];
    activeState = null;
    scanDevices = const [];
    _selectedBleDeviceId = null;
    connectedBleDevice = null;
    _connectedCharacteristic = null;
    bluetoothMessage = '尚未选择蓝牙设备。';
    currentTab = 0;
    notifyListeners();
  }

  void _restartPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => refreshWorkbenchState(silent: true),
    );
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool requiresAuth = false,
  }) async {
    if (baseUrl.isEmpty) {
      throw const PortalException('请先设置 Worker 地址。');
    }
    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri);
    request.headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (requiresAuth) {
      final token = _sessionToken;
      if (token == null || token.isEmpty) {
        throw const PortalException('未登录');
      }
      request.headers['Authorization'] = 'Bearer $token';
    }
    final response = await _client.send(request);
    final materialized = await http.Response.fromStream(response);
    final decoded = materialized.bodyBytes.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(utf8.decode(materialized.bodyBytes))
              as Map<String, dynamic>;
    if (materialized.statusCode >= 400) {
      throw PortalException(
        decoded['error']?.toString() ?? '请求失败: ${materialized.statusCode}',
        statusCode: materialized.statusCode,
      );
    }
    return decoded;
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      await action();
    } on PortalException catch (error) {
      statusMessage = error.message;
      notifyListeners();
    } catch (error) {
      statusMessage = error.toString();
      notifyListeners();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _bluetoothPushTimer?.cancel();
    _scanSubscription?.cancel();
    _connectionSubscription?.cancel();
    _client.close();
    super.dispose();
  }
}

enum AuthMode { login, register }

enum UserRole { dom, sub, invalid, unbound }

class UserProfile {
  const UserProfile({
    required this.account,
    this.id,
    this.dom = '',
    this.sub = '',
  });

  final int? id;
  final String account;
  final String dom;
  final String sub;

  UserRole get role {
    final hasDom = dom.trim().isNotEmpty;
    final hasSub = sub.trim().isNotEmpty;
    if (hasDom && hasSub) {
      return UserRole.invalid;
    }
    if (hasSub) {
      return UserRole.dom;
    }
    if (hasDom) {
      return UserRole.sub;
    }
    return UserRole.unbound;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as int?,
      account: json['account']?.toString() ?? '',
      dom: json['dom']?.toString() ?? '',
      sub: json['sub']?.toString() ?? '',
    );
  }
}

class LockViewState {
  const LockViewState({
    required this.user,
    this.actor,
    required this.locked,
    required this.remainingTime,
    required this.deviceOnline,
    this.unlockTime,
    this.scheduledAt,
    this.domMessage = '',
    this.updatedAt,
    this.updatedBy = '',
  });

  final UserProfile user;
  final UserProfile? actor;
  final bool locked;
  final DateTime? unlockTime;
  final DateTime? scheduledAt;
  final String remainingTime;
  final String domMessage;
  final bool deviceOnline;
  final DateTime? updatedAt;
  final String updatedBy;

  int? get totalDurationMs {
    if (unlockTime == null || scheduledAt == null) {
      return null;
    }
    return math.max(unlockTime!.difference(scheduledAt!).inMilliseconds, 0);
  }

  LockViewState copyWith({bool? deviceOnline}) {
    return LockViewState(
      user: user,
      actor: actor,
      locked: locked,
      unlockTime: unlockTime,
      scheduledAt: scheduledAt,
      remainingTime: remainingTime,
      domMessage: domMessage,
      deviceOnline: deviceOnline ?? this.deviceOnline,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
    );
  }

  factory LockViewState.fromJson(Map<String, dynamic> json) {
    return LockViewState(
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      actor: json['actor'] is Map<String, dynamic>
          ? UserProfile.fromJson(json['actor'] as Map<String, dynamic>)
          : null,
      locked: json['locked'] == true,
      unlockTime: parseDateTime(json['unlockTime']),
      scheduledAt: parseDateTime(json['scheduledAt']),
      remainingTime: json['remainingTime']?.toString() ?? '--:--:--',
      domMessage: json['domMessage']?.toString() ?? '',
      deviceOnline: json['deviceOnline'] == true,
      updatedAt: parseDateTime(json['updatedAt']),
      updatedBy: json['updatedBy']?.toString() ?? '',
    );
  }
}

class GraphData {
  const GraphData({required this.nodes, required this.links});

  final List<GraphNode> nodes;
  final List<GraphLink> links;

  factory GraphData.fromJson(Map<String, dynamic> json) {
    return GraphData(
      nodes: ((json['nodes'] as List<dynamic>? ?? const []))
          .map((item) => GraphNode.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      links: ((json['links'] as List<dynamic>? ?? const []))
          .map((item) => GraphLink.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class GraphNode {
  const GraphNode({
    required this.id,
    required this.label,
    required this.dom,
    required this.sub,
  });

  final String id;
  final String label;
  final String dom;
  final String sub;

  factory GraphNode.fromJson(Map<String, dynamic> json) {
    return GraphNode(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      dom: json['dom']?.toString() ?? '',
      sub: json['sub']?.toString() ?? '',
    );
  }
}

class GraphLink {
  const GraphLink({required this.source, required this.target});

  final String source;
  final String target;

  factory GraphLink.fromJson(Map<String, dynamic> json) {
    return GraphLink(
      source: json['source']?.toString() ?? '',
      target: json['target']?.toString() ?? '',
    );
  }
}

class PortalException implements Exception {
  const PortalException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

DateTime? parseDateTime(Object? value) {
  if (value == null) {
    return null;
  }
  final text = value.toString();
  if (text.isEmpty) {
    return null;
  }
  return DateTime.tryParse(text)?.toLocal();
}

(String, String, String)? parseRemainingTime(String value) {
  final match = RegExp(r'^(\d{2,}):(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) {
    return null;
  }
  return (match.group(1)!, match.group(2)!, match.group(3)!);
}

String formatDateTime(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}';
}

String roleSymbol(UserRole role) {
  return switch (role) {
    UserRole.dom => 'DOM',
    UserRole.sub => 'SUB',
    UserRole.invalid => 'ERR',
    UserRole.unbound => 'CB',
  };
}
