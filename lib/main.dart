import 'package:flutter/material.dart';
import 'package:graphview/GraphView.dart';
import 'dart:async';

void main() {
  runApp(const GraphApp());
}

class GraphApp extends StatefulWidget {
  const GraphApp({super.key});

  @override
  State<GraphApp> createState() => _GraphAppState();
}

class _GraphAppState extends State<GraphApp> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shreya\'s Graph Builder',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueGrey,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.pink,
          brightness: Brightness.dark,
        ),
      ),
      home: GraphPage(
        onToggleTheme: () {
          setState(() {
            isDark = !isDark;
          });
        },
      ),
    );
  }
}

class GraphPage extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const GraphPage({super.key, required this.onToggleTheme});

  @override
  State<GraphPage> createState() => _GraphPageState();
}

class _GraphPageState extends State<GraphPage> with TickerProviderStateMixin {
  final Graph graph = Graph()..isTree = true;
  final BuchheimWalkerConfiguration builder = BuchheimWalkerConfiguration();
  final TransformationController _transformationController =
      TransformationController();
  late AnimationController _panAnimationController;
  late AnimationController _pulseAnimationController;
  late Animation<double> _pulseAnimation;

  Node? activeNode;
  int counter = 1;

  @override
  void initState() {
    super.initState();
    Node root = Node.Id("1");
    graph.addNode(root);
    activeNode = root;

    builder
      ..siblingSeparation = (40)
      ..levelSeparation = (80)
      ..subtreeSeparation = (50)
      ..orientation = BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM;

    _panAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _pulseAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 12.0, end: 18.0).animate(
      CurvedAnimation(
        parent: _pulseAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenWidth = MediaQuery.of(context).size.width;
      final screenHeight = MediaQuery.of(context).size.height;
      _transformationController.value = Matrix4.identity()
        ..translate(screenWidth / 2 - 25, screenHeight / 2 - 25);
    });
  }

  @override
  void dispose() {
    _panAnimationController.dispose();
    _pulseAnimationController.dispose();
    super.dispose();
  }

  void addChild() {
    final newNode = Node.Id((++counter).toString());
    setState(() {
      graph.addEdge(activeNode!, newNode);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenWidth = MediaQuery.of(context).size.width;
      final screenHeight = MediaQuery.of(context).size.height;

      final targetX = -newNode.x + (screenWidth / 2) - (newNode.width / 2);
      final targetY = -newNode.y + (screenHeight / 2) - (newNode.height / 2);
      final targetMatrix = Matrix4.identity()..translate(targetX, targetY);

      final animation =
          Matrix4Tween(
            begin: _transformationController.value,
            end: targetMatrix,
          ).animate(
            CurvedAnimation(
              parent: _panAnimationController,
              curve: Curves.easeOut,
            ),
          );

      animation.addListener(() {
        _transformationController.value = animation.value;
      });

      _panAnimationController.reset();
      _panAnimationController.forward();
    });
  }

  void deleteActive() async {
    if (activeNode == null || activeNode!.key?.value == "1") return;

    Node deleting = activeNode!;

    Node? parentNode;
    try {
      final edge = graph.edges.firstWhere((e) => e.destination == deleting);
      parentNode = edge.source;
    } catch (e) {
      parentNode = null;
    }

    setState(() {
      activeNode = parentNode ?? graph.getNodeUsingId("1");
    });

    await Future.delayed(const Duration(milliseconds: 300));
    setState(() {
      graph.removeNode(deleting);
    });
  }

  Widget nodeWidget(String id, bool isActive, {double pulseValue = 12.0}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surfaceVariant,
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: Theme.of(context).colorScheme.primary,
                  blurRadius: pulseValue,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
      child: Text(
        id,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isActive
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Shreya's Graph Builder",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1a0a24), Color(0xFFa31f67)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: InteractiveViewer(
        // The body is now just the InteractiveViewer
        transformationController: _transformationController,
        constrained: false,
        boundaryMargin: const EdgeInsets.all(100),
        minScale: 0.01,
        maxScale: 5.0,
        child: GraphView(
          graph: graph,
          algorithm: BuchheimWalkerAlgorithm(
            builder,
            TreeEdgeRenderer(builder),
          ),
          builder: (Node node) {
            String id = node.key!.value as String;
            bool isActive = node == activeNode;

            return AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      activeNode = node;
                    });
                  },
                  child: nodeWidget(
                    id,
                    isActive,
                    pulseValue: isActive ? _pulseAnimation.value : 12.0,
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "add",
            onPressed: addChild,
            tooltip: 'Add Child',
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: "delete",
            onPressed: deleteActive,
            tooltip: 'Delete Node',
            child: const Icon(Icons.delete),
          ),
        ],
      ),
    );
  }
}
