import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

// -----------------------------------------------------------------------------
// COLORES
// -----------------------------------------------------------------------------
class AppColors {
  static const naranja = Color(0xFFF15A29);
  static const azul = Color(0xFF1B4F72);
  static const fondo = Color(0xFFF2F2F2);
}

Widget camisetaEquipo(Color color, {double size = 18}) {
  final esBlanco = color == Colors.white;

  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(
        color: esBlanco ? Colors.black : Colors.transparent,
        width: 1,
      ),
    ),
  );
}

Widget equipoConEscudoYCamiseta({
  required String nombre,
  Uint8List? escudo,
  required Color color,
  bool alignRight = false,
}) {
  final bool esBlanco = color == Colors.white;

  final nombreWidget = Text(
    nombre,
    style: TextStyle(
      color: Colors.black, // 🔹 en partidos siempre negro
      fontWeight: FontWeight.bold,
    ),
    overflow: TextOverflow.ellipsis,
  );

  final escudoWidget = escudo != null
      ? CircleAvatar(radius: 14, backgroundImage: MemoryImage(escudo))
      : const CircleAvatar(radius: 14, child: Icon(Icons.shield, size: 14));

  final camiseta = camisetaEquipo(color, size: 18);

  final children = [
    escudoWidget,
    const SizedBox(width: 4), // 🔹 pegado al escudo
    nombreWidget,
    const SizedBox(width: 6),
    camiseta,
  ];

  return Row(
    mainAxisAlignment: alignRight
        ? MainAxisAlignment.end
        : MainAxisAlignment.start,
    children: alignRight ? children.reversed.toList() : children,
  );
}

const List<Color> coloresEquipacion = [
  Colors.red,
  Colors.blue,
  Colors.green,
  Colors.yellow,
  Colors.orange,
  Colors.purple,
  Colors.pink,
  Colors.teal,
  Colors.cyan,
  Colors.indigo,
  Colors.brown,
  Colors.grey,
  Colors.black,
  Colors.white,
  Color(0xFF1ABC9C),
  Color(0xFF2ECC71),
  Color(0xFF3498DB),
  Color(0xFFE74C3C),
  Color(0xFFF39C12),
  Color(0xFF7F8C8D),
];

// -----------------------------------------------------------------------------
// APP
// -----------------------------------------------------------------------------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Torneo',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.fondo,
        primaryColor: AppColors.naranja,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.naranja,
          foregroundColor: Colors.white,
        ),
      ),
      home: const TorneoPage(),
    );
  }
}

// -----------------------------------------------------------------------------
// MODELOS
// -----------------------------------------------------------------------------
class Equipo {
  String nombre;
  Uint8List? escudo;
  Color color;

  Equipo(this.nombre, this.escudo, this.color);
}

class Partido {
  String local;
  String visitante;
  int golesLocal;
  int golesVisitante;
  String? pabellon;
  DateTime? fecha;

  Partido(
    this.local,
    this.visitante, {
    this.golesLocal = 0,
    this.golesVisitante = 0,
    this.pabellon,
    this.fecha,
  });

  Partido copia() => Partido(
    local,
    visitante,
    golesLocal: golesLocal,
    golesVisitante: golesVisitante,
    pabellon: pabellon,
    fecha: fecha,
  );
}

// -----------------------------------------------------------------------------
// MODELOS FASE FINAL
// -----------------------------------------------------------------------------
// -----------------------------------------------------------------------------
// MODELOS FASE FINAL
// -----------------------------------------------------------------------------

class PartidoFinal {
  String local;
  String visitante;
  int golesLocal;
  int golesVisitante;
  String? pabellon;
  DateTime? fecha;

  PartidoFinal({
    required this.local,
    required this.visitante,
    this.golesLocal = 0,
    this.golesVisitante = 0,
    this.pabellon,
    this.fecha,
  });

  bool get hayEmpate => golesLocal == golesVisitante;

  String get ganador => golesLocal > golesVisitante ? local : visitante;
}

class RondaFinal {
  String nombre;
  List<PartidoFinal> partidos;
  List<String>? equiposPendientes;

  RondaFinal({
    required this.nombre,
    required this.partidos,
    this.equiposPendientes,
  });
}

class FaseFinal {
  List<RondaFinal> rondas;

  FaseFinal({required this.rondas});
}

class ReglaClasificacion {
  final int posicion; // 1 = primeros, 2 = segundos, 3 = terceros
  final bool mejores; // true = solo los mejores
  final int? cuantos; // null = pasan todos

  ReglaClasificacion({
    required this.posicion,
    required this.mejores,
    this.cuantos,
  });
}

// -----------------------------------------------------------------------------
// PÁGINA PRINCIPAL
// -----------------------------------------------------------------------------
class TorneoPage extends StatefulWidget {
  const TorneoPage({super.key});

  @override
  State<TorneoPage> createState() => _TorneoPageState();
}

class _TorneoPageState extends State<TorneoPage> {
  List<PartidoFinal> emparejarAleatorioConRestricciones(
    List<Map<String, dynamic>> equipos,
  ) {
    final usados = <String>{};
    final partidos = <PartidoFinal>[];

    final copia = List<Map<String, dynamic>>.from(equipos)..shuffle();

    for (final a in copia) {
      if (usados.contains(a["equipo"])) continue;

      final posibles = copia.where((b) {
        if (usados.contains(b["equipo"])) return false;
        if (a["equipo"] == b["equipo"]) return false;

        // ❌ mismos primeros / segundos / terceros
        if (a["posicion"] == b["posicion"]) return false;

        // ❌ mismo grupo
        if (a["grupo"] == b["grupo"]) return false;

        return true;
      }).toList();

      if (posibles.isEmpty) {
        throw Exception("No se pudo emparejar respetando las restricciones");
      }

      final b = posibles.first;

      usados.add(a["equipo"]);
      usados.add(b["equipo"]);

      partidos.add(PartidoFinal(local: a["equipo"], visitante: b["equipo"]));
    }

    return partidos;
  }

  bool isAdmin = false;
  final adminPass = "1234";

  final categorias = [
    "Prebenjamín",
    "Benjamín",
    "Alevín",
    "Infantil",
    "Cadete",
    "Juvenil",
    "Femenina",
  ];

  String _nombreRonda(int equipos) {
    switch (equipos) {
      case 16:
        return "Octavos";
      case 8:
        return "Cuartos";
      case 4:
        return "Semifinales";
      case 2:
        return "Final";
      default:
        return "Ronda de $equipos";
    }
  }

  final Map<String, Map<String, List<Equipo>>> grupos = {};
  final Map<String, Map<String, List<Partido>>> partidos = {};
  final Map<String, FaseFinal?> fasesFinales = {};

  final picker = ImagePicker();
  final rnd = Random();
  int groupIndex = 1;

  @override
  void initState() {
    super.initState();
    for (final c in categorias) {
      grupos[c] = {};
      partidos[c] = {};
      fasesFinales[c] = null;
    }
  }

  List<String> obtenerClasificadosCategoria(String categoria) {
    final List<String> clasificados = [];

    grupos[categoria]!.forEach((grupo, equipos) {
      final listaPartidos = partidos[categoria]![grupo]!;

      final tabla = <String, int>{for (var e in equipos) e.nombre: 0};

      for (final p in listaPartidos) {
        if (p.golesLocal > p.golesVisitante) {
          tabla[p.local] = tabla[p.local]! + 3;
        } else if (p.golesLocal < p.golesVisitante) {
          tabla[p.visitante] = tabla[p.visitante]! + 3;
        } else {
          tabla[p.local] = tabla[p.local]! + 1;
          tabla[p.visitante] = tabla[p.visitante]! + 1;
        }
      }

      final ordenados = tabla.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // 👉 Por ahora pasan los 2 primeros de cada grupo
      clasificados.addAll(ordenados.take(2).map((e) => e.key));
    });

    return clasificados;
  }

  List<Map<String, dynamic>> obtenerRankingGlobal(String categoria) {
    final List<Map<String, dynamic>> ranking = [];

    grupos[categoria]!.forEach((grupo, equipos) {
      final listaPartidos = partidos[categoria]![grupo]!;

      final tabla = <String, Map<String, int>>{
        for (var e in equipos) e.nombre: {"PTS": 0, "DG": 0, "GF": 0},
      };

      for (final p in listaPartidos) {
        // empate no válido (misma lógica que clasificación)
        final empateNoValido =
            p.golesLocal == p.golesVisitante &&
            p.fecha != null &&
            DateTime.now().isBefore(p.fecha!.add(const Duration(hours: 2)));

        if (empateNoValido) continue;

        tabla[p.local]!["GF"] = tabla[p.local]!["GF"]! + p.golesLocal;
        tabla[p.local]!["DG"] =
            tabla[p.local]!["DG"]! + (p.golesLocal - p.golesVisitante);

        tabla[p.visitante]!["GF"] =
            tabla[p.visitante]!["GF"]! + p.golesVisitante;
        tabla[p.visitante]!["DG"] =
            tabla[p.visitante]!["DG"]! + (p.golesVisitante - p.golesLocal);

        if (p.golesLocal > p.golesVisitante) {
          tabla[p.local]!["PTS"] = tabla[p.local]!["PTS"]! + 3;
        } else if (p.golesLocal < p.golesVisitante) {
          tabla[p.visitante]!["PTS"] = tabla[p.visitante]!["PTS"]! + 3;
        } else {
          tabla[p.local]!["PTS"] = tabla[p.local]!["PTS"]! + 1;
          tabla[p.visitante]!["PTS"] = tabla[p.visitante]!["PTS"]! + 1;
        }
      }

      final ordenados = tabla.entries.toList()
        ..sort((a, b) {
          if (b.value["PTS"] != a.value["PTS"]) {
            return b.value["PTS"]!.compareTo(a.value["PTS"]!);
          }
          if (b.value["DG"] != a.value["DG"]) {
            return b.value["DG"]!.compareTo(a.value["DG"]!);
          }
          return b.value["GF"]!.compareTo(a.value["GF"]!);
        });

      for (int i = 0; i < ordenados.length; i++) {
        ranking.add({
          "equipo": ordenados[i].key,
          "posicion": i + 1,
          "grupo": grupo,
          "PTS": ordenados[i].value["PTS"],
          "DG": ordenados[i].value["DG"],
          "GF": ordenados[i].value["GF"],
        });
      }
    });

    return ranking;
  }

  void crearFaseFinalConReglas(
    String categoria,
    List<ReglaClasificacion> reglas, {
    required bool emparejamientoAleatorio,
  }) {
    final ranking = obtenerRankingGlobal(categoria);

    List<String> clasificados = [];

    for (final regla in reglas) {
      List<Map<String, dynamic>> candidatos = ranking
          .where((e) => e["posicion"] == regla.posicion)
          .toList();

      if (regla.mejores) {
        candidatos.sort((a, b) {
          if (b["PTS"] != a["PTS"]) {
            return b["PTS"].compareTo(a["PTS"]);
          }
          if (b["DG"] != a["DG"]) {
            return b["DG"].compareTo(a["DG"]);
          }
          return b["GF"].compareTo(a["GF"]);
        });

        candidatos = candidatos.take(regla.cuantos!).toList();
      }

      clasificados.addAll(candidatos.map((e) => e["equipo"] as String));
    }

    clasificados = clasificados.toSet().toList();

    if (clasificados.length < 2 || clasificados.length.isOdd) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Número de equipos inválido")),
      );
      return;
    }

    final equiposClasificados = ranking
        .where((e) => clasificados.contains(e["equipo"]))
        .toList();

    List<RondaFinal> rondas = [];

    try {
      if (emparejamientoAleatorio) {
        final partidos = emparejarAleatorioConRestricciones(
          equiposClasificados,
        );

        rondas.add(
          RondaFinal(
            nombre: _nombreRonda(partidos.length * 2),
            partidos: partidos,
          ),
        );
      } else {
        rondas.add(
          RondaFinal(
            nombre: _nombreRonda(equiposClasificados.length),
            partidos: [],
            equiposPendientes: equiposClasificados
                .map((e) => e["equipo"] as String)
                .toList(),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
      return;
    }

    // ✅ SOLO UN setState Y DENTRO DE LA FUNCIÓN
    setState(() {
      fasesFinales[categoria] = FaseFinal(rondas: rondas);
    });
  }

  void _confirmarEliminarFaseFinal(String categoria) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar fase final"),
        content: const Text(
          "¿Seguro que quieres eliminar la fase final?\n\n"
          "Esta acción no se puede deshacer.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                fasesFinales[categoria] = null;
              });
              Navigator.pop(context);
            },
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ADMIN
  // ---------------------------------------------------------------------------
  Future<void> toggleAdmin() async {
    if (isAdmin) {
      setState(() => isAdmin = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Modo administrador desactivado")),
      );
      return;
    }

    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Modo administrador"),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: "Contraseña"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text == adminPass),
            child: const Text("Aceptar"),
          ),
        ],
      ),
    );

    if (ok == true) {
      setState(() => isAdmin = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Modo administrador activado")),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // UTILIDADES
  // ---------------------------------------------------------------------------
  Future<Uint8List?> pickEscudo() async {
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  List<Partido> generarRoundRobin(List<String> equipos) {
    final list = List<String>.from(equipos)..shuffle(rnd);
    if (list.length.isOdd) list.add("BYE");

    final n = list.length;
    final mitad = n ~/ 2;
    List<String> rot = List.from(list);
    List<Partido> res = [];

    for (int r = 0; r < n - 1; r++) {
      for (int i = 0; i < mitad; i++) {
        final a = rot[i];
        final b = rot[n - 1 - i];
        if (a != "BYE" && b != "BYE") {
          res.add(Partido(a, b));
        }
      }
      final last = rot.removeLast();
      rot.insert(1, last);
    }
    return res;
  }

  // ---------------------------------------------------------------------------
  // CREAR GRUPO
  // ---------------------------------------------------------------------------
  Future<void> crearGrupo(String categoria) async {
    if (!isAdmin) return;

    int num = 4;

    final selected = await showDialog<int>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocalState) {
          return AlertDialog(
            title: const Text("Número de equipos"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<int>(
                  value: 3,
                  groupValue: num,
                  title: const Text("3 equipos"),
                  onChanged: (v) {
                    setLocalState(() {
                      num = v!;
                    });
                  },
                ),
                RadioListTile<int>(
                  value: 4,
                  groupValue: num,
                  title: const Text("4 equipos"),
                  onChanged: (v) {
                    setLocalState(() {
                      num = v!;
                    });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, num),
                child: const Text("Aceptar"),
              ),
            ],
          );
        },
      ),
    );

    if (selected == null) return;

    List<Equipo> equipos = [];
    for (int i = 1; i <= selected; i++) {
      final ctrl = TextEditingController();
      Uint8List? escudo;
      Color colorSeleccionado = coloresEquipacion.first;

      final eq = await showDialog<Equipo>(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return StatefulBuilder(
            builder: (context, setLocalState) {
              return AlertDialog(
                title: Text("Equipo $i"),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: ctrl,
                      decoration: const InputDecoration(
                        labelText: "Nombre del equipo",
                      ),
                    ),

                    const SizedBox(height: 8),

                    ElevatedButton.icon(
                      icon: const Icon(Icons.image),
                      label: const Text("Escudo"),
                      onPressed: () async {
                        escudo = await pickEscudo();
                      },
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      "Color de la equipación",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 8),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: coloresEquipacion.map((color) {
                        final bool seleccionado = color == colorSeleccionado;

                        return GestureDetector(
                          onTap: () {
                            setLocalState(() {
                              colorSeleccionado = color;
                            });
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: seleccionado
                                    ? Colors.black
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancelar"),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(
                        context,
                        Equipo(ctrl.text, escudo, colorSeleccionado),
                      );
                    },
                    child: const Text("Aceptar"),
                  ),
                ],
              );
            },
          );
        },
      );

      if (eq == null || eq.nombre.trim().isEmpty) return;
      equipos.add(eq);
    }

    final nombreGrupo = "Grupo ${groupIndex++}";
    setState(() {
      grupos[categoria]![nombreGrupo] = equipos;
      partidos[categoria]![nombreGrupo] = generarRoundRobin(
        equipos.map((e) => e.nombre).toList(),
      );
    });
  }

  void _mostrarDialogoCrearFaseFinal(String categoria) {
    bool primeros = true;
    bool segundos = false;
    bool terceros = false;

    bool mejoresPrimeros = false;
    bool mejoresSegundos = false;
    bool mejoresTerceros = false;

    bool emparejamientoAleatorio = true;

    int cuantosPrimeros = 2;
    int cuantosSegundos = 2;
    int cuantosTerceros = 2;

    showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateLocal) {
            return AlertDialog(
              title: const Text("Crear fase final"),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    // ---------- PRIMEROS ----------
                    CheckboxListTile(
                      title: const Text("Pasan los primeros"),
                      value: primeros,
                      onChanged: (v) => setStateLocal(() => primeros = v!),
                    ),
                    if (primeros)
                      SwitchListTile(
                        title: const Text("Solo los mejores primeros"),
                        value: mejoresPrimeros,
                        onChanged: (v) =>
                            setStateLocal(() => mejoresPrimeros = v),
                      ),
                    if (primeros && mejoresPrimeros)
                      TextField(
                        decoration: const InputDecoration(labelText: "Cuántos"),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => cuantosPrimeros =
                            int.tryParse(v) ?? cuantosPrimeros,
                      ),

                    const Divider(),

                    // ---------- SEGUNDOS ----------
                    CheckboxListTile(
                      title: const Text("Pasan los segundos"),
                      value: segundos,
                      onChanged: (v) => setStateLocal(() => segundos = v!),
                    ),
                    if (segundos)
                      SwitchListTile(
                        title: const Text("Solo los mejores segundos"),
                        value: mejoresSegundos,
                        onChanged: (v) =>
                            setStateLocal(() => mejoresSegundos = v),
                      ),
                    if (segundos && mejoresSegundos)
                      TextField(
                        decoration: const InputDecoration(labelText: "Cuántos"),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => cuantosSegundos =
                            int.tryParse(v) ?? cuantosSegundos,
                      ),

                    const Divider(),

                    // ---------- TERCEROS ----------
                    CheckboxListTile(
                      title: const Text("Pasan los terceros"),
                      value: terceros,
                      onChanged: (v) => setStateLocal(() => terceros = v!),
                    ),
                    if (terceros)
                      SwitchListTile(
                        title: const Text("Solo los mejores terceros"),
                        value: mejoresTerceros,
                        onChanged: (v) =>
                            setStateLocal(() => mejoresTerceros = v),
                      ),
                    if (terceros && mejoresTerceros)
                      TextField(
                        decoration: const InputDecoration(labelText: "Cuántos"),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => cuantosTerceros =
                            int.tryParse(v) ?? cuantosTerceros,
                      ),

                    const Divider(),

                    // ---------- EMPAREJAMIENTO ----------
                    const Text(
                      "Emparejamiento",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    RadioListTile<bool>(
                      title: const Text("Aleatorio"),
                      value: true,
                      groupValue: emparejamientoAleatorio,
                      onChanged: (v) =>
                          setStateLocal(() => emparejamientoAleatorio = v!),
                    ),

                    RadioListTile<bool>(
                      title: const Text("Manual"),
                      value: false,
                      groupValue: emparejamientoAleatorio,
                      onChanged: (v) =>
                          setStateLocal(() => emparejamientoAleatorio = v!),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancelar"),
                ),
                ElevatedButton(
                  child: const Text("Crear"),
                  onPressed: () {
                    final reglas = <ReglaClasificacion>[];

                    if (primeros) {
                      reglas.add(
                        ReglaClasificacion(
                          posicion: 1,
                          mejores: mejoresPrimeros,
                          cuantos: mejoresPrimeros ? cuantosPrimeros : null,
                        ),
                      );
                    }

                    if (segundos) {
                      reglas.add(
                        ReglaClasificacion(
                          posicion: 2,
                          mejores: mejoresSegundos,
                          cuantos: mejoresSegundos ? cuantosSegundos : null,
                        ),
                      );
                    }

                    if (terceros) {
                      reglas.add(
                        ReglaClasificacion(
                          posicion: 3,
                          mejores: mejoresTerceros,
                          cuantos: mejoresTerceros ? cuantosTerceros : null,
                        ),
                      );
                    }

                    crearFaseFinalConReglas(
                      categoria,
                      reglas,
                      emparejamientoAleatorio: emparejamientoAleatorio,
                    );

                    Navigator.pop(context);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // TILE CATEGORÍA
  // ---------------------------------------------------------------------------
  Widget categoriaTile(String categoria) {
    return ExpansionTile(
      title: Text(categoria),
      children: [
        // ---------------- CREAR GRUPO ----------------
        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.group_add),
            title: const Text("Crear grupo"),
            onTap: () {
              Navigator.pop(context);
              crearGrupo(categoria);
            },
          ),

        // ---------------- GRUPOS ----------------
        ...grupos[categoria]!.keys.map((grupoNombre) {
          final equipos = grupos[categoria]![grupoNombre]!;
          final listaPartidos = partidos[categoria]![grupoNombre]!;

          final Map<String, Uint8List?> escudos = {
            for (var e in equipos) e.nombre: e.escudo,
          };

          final Map<String, Color> colores = {
            for (var e in equipos) e.nombre: e.color,
          };

          return ExpansionTile(
            title: Text(grupoNombre),
            children: [
              // ---- CLASIFICACIÓN ----
              ListTile(
                leading: const Icon(Icons.leaderboard),
                title: const Text("Clasificación"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ClasificacionPage(
                        categoria: "$categoria - $grupoNombre",
                        equipos: equipos.map((e) => e.nombre).toList(),
                        partidos: listaPartidos,
                        escudos: escudos,
                        colores: colores,
                      ),
                    ),
                  );
                },
              ),

              // ---- PARTIDOS ----
              ListTile(
                leading: const Icon(Icons.sports_soccer),
                title: const Text("Partidos"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PartidosPage(
                        categoria: "$categoria - $grupoNombre",
                        partidos: listaPartidos,
                        escudos: escudos,
                        colores: colores,
                        isAdmin: isAdmin,
                        onGuardar: (nuevos) {
                          setState(() {
                            partidos[categoria]![grupoNombre] = nuevos;
                          });
                        },
                      ),
                    ),
                  );
                },
              ),

              // ---- EDITAR GRUPO (NUEVO) ----
              if (isAdmin)
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text("Editar grupo"),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditarGrupoPage(
                          categoria: categoria,
                          nombreGrupo: grupoNombre,
                          equipos: equipos,
                          onGuardar: (equiposEditados) {
                            setState(() {
                              grupos[categoria]![grupoNombre] = equiposEditados;

                              // Regenerar partidos con los nuevos nombres
                              partidos[categoria]![grupoNombre] =
                                  generarRoundRobin(
                                    equiposEditados
                                        .map((e) => e.nombre)
                                        .toList(),
                                  );
                            });
                          },
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        }).toList(),

        const Divider(),

        // ---------------- FASE FINAL ----------------
        // ---------------- FASE FINAL ----------------
        if (isAdmin && fasesFinales[categoria] == null)
          ListTile(
            leading: const Icon(Icons.emoji_events),
            title: const Text("Crear fase final"),
            onTap: () {
              _mostrarDialogoCrearFaseFinal(categoria);
            },
          )
        else
          ExpansionTile(
            leading: const Icon(Icons.emoji_events),
            title: const Text("Fase final"),
            children: [
              // -------- VER --------
              ListTile(
                leading: const Icon(Icons.visibility),
                title: const Text("Ver fase final"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FaseFinalPage(
                        categoria: categoria,
                        faseFinal: fasesFinales[categoria]!,
                        isAdmin: isAdmin,
                        escudos: {
                          for (var g in grupos[categoria]!.values.expand(
                            (e) => e,
                          ))
                            g.nombre: g.escudo,
                        },
                        colores: {
                          for (var g in grupos[categoria]!.values.expand(
                            (e) => e,
                          ))
                            g.nombre: g.color,
                        },
                      ),
                    ),
                  );
                },
              ),

              // -------- EDITAR --------
              if (isAdmin)
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text("Editar fase final"),
                  onTap: () {
                    _mostrarDialogoCrearFaseFinal(categoria);
                  },
                ),

              // -------- ELIMINAR --------
              if (isAdmin)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    "Eliminar fase final",
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    _confirmarEliminarFaseFinal(categoria);
                  },
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("III TCR"),
        actions: [
          IconButton(
            icon: Icon(isAdmin ? Icons.logout : Icons.admin_panel_settings),
            onPressed: toggleAdmin,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: AppColors.naranja),
              child: Text(
                "Menú",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // ---------------- CATEGORÍAS ----------------
            // ---------------- CATEGORÍAS ----------------
            ExpansionTile(
              leading: const Icon(Icons.sports_soccer),
              title: const Text("Categorías"),
              children: categorias.map((categoria) {
                return categoriaTile(categoria); // 👈 CLAVE
              }).toList(),
            ),

            const Divider(),

            // ---------------- PABELLONES ----------------
            ExpansionTile(
              leading: const Icon(Icons.location_on),
              title: const Text("Pabellones"),
              children: const [
                ListTile(title: Text("Pabellón 1")),
                ListTile(title: Text("Pabellón 2")),
                ListTile(title: Text("Pabellón 3")),
              ],
            ),

            const Divider(),

            // ---------------- CONTACTO ----------------
            ExpansionTile(
              leading: const Icon(Icons.contact_phone),
              title: const Text("Contacto"),
              children: const [
                ListTile(
                  leading: Icon(Icons.phone),
                  title: Text("Teléfono"),
                  subtitle: Text("+34 669 167 701"),
                ),
                ListTile(
                  leading: Icon(Icons.phone),
                  title: Text("Teléfono"),
                  subtitle: Text("+34 618 081 010"),
                ),
                ListTile(
                  leading: Icon(Icons.email),
                  title: Text("Email"),
                  subtitle: Text("torneointernacionalcdr@gmail.com"),
                ),
              ],
            ),

            const Divider(),

            // ---------------- CARTEL ----------------
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text("Cartel"),
              onTap: () {
                Navigator.pop(context); // cerrar drawer

                showModalBottomSheet(
                  context: context,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  builder: (_) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 12),

                      ListTile(
                        leading: const Icon(Icons.visibility),
                        title: const Text("Ver cartel"),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const VerCartelPage(),
                            ),
                          );
                        },
                      ),

                      ListTile(
                        leading: const Icon(Icons.download),
                        title: const Text("Descargar cartel"),
                        onTap: () {
                          Navigator.pop(context);
                          _descargarCartel(context);
                        },
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: AppColors.naranja,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // -------- TEXTO --------
              const Text(
                "III TORNEO INTERNACIONAL",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "26 · 27 · 28 DE JUNIO",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "CIUDAD RODRIGO",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              // -------- CARTEL --------
              Image.asset(
                "assets/logo_torneo.jpg",
                fit: BoxFit.contain,
                width: 260, // 👈 ajusta aquí el tamaño
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CLASIFICACIÓN
// -----------------------------------------------------------------------------
class ClasificacionPage extends StatelessWidget {
  final String categoria;
  final List<String> equipos;
  final List<Partido> partidos;
  final Map<String, Uint8List?> escudos;
  final Map<String, Color> colores;

  const ClasificacionPage({
    super.key,
    required this.categoria,
    required this.equipos,
    required this.partidos,
    required this.escudos,
    required this.colores,
  });

  Map<String, Map<String, int>> _calcularTabla() {
    final tabla = {
      for (var e in equipos)
        e: {
          "PJ": 0,
          "G": 0,
          "E": 0,
          "P": 0,
          "GF": 0,
          "GC": 0,
          "DG": 0,
          "PTS": 0,
        },
    };

    for (final p in partidos) {
      // ⛔ Partido NO jugado todavía
      final bool noJugado =
          p.golesLocal == 0 && p.golesVisitante == 0 && p.fecha == null;

      if (noJugado) continue; // ❌ NO cuenta para nada

      // ⛔ Empate con fecha futura (tu regla de +2h)
      final bool empateNoValido =
          p.golesLocal == p.golesVisitante &&
          p.fecha != null &&
          DateTime.now().isBefore(p.fecha!.add(const Duration(hours: 2)));

      if (empateNoValido) continue;

      // ✅ Partido válido
      tabla[p.local]!["PJ"] = tabla[p.local]!["PJ"]! + 1;
      tabla[p.visitante]!["PJ"] = tabla[p.visitante]!["PJ"]! + 1;

      tabla[p.local]!["GF"] = tabla[p.local]!["GF"]! + p.golesLocal;
      tabla[p.local]!["GC"] = tabla[p.local]!["GC"]! + p.golesVisitante;

      tabla[p.visitante]!["GF"] = tabla[p.visitante]!["GF"]! + p.golesVisitante;
      tabla[p.visitante]!["GC"] = tabla[p.visitante]!["GC"]! + p.golesLocal;

      if (p.golesLocal > p.golesVisitante) {
        tabla[p.local]!["G"] = tabla[p.local]!["G"]! + 1;
        tabla[p.local]!["PTS"] = tabla[p.local]!["PTS"]! + 3;
        tabla[p.visitante]!["P"] = tabla[p.visitante]!["P"]! + 1;
      } else if (p.golesLocal < p.golesVisitante) {
        tabla[p.visitante]!["G"] = tabla[p.visitante]!["G"]! + 1;
        tabla[p.visitante]!["PTS"] = tabla[p.visitante]!["PTS"]! + 3;
        tabla[p.local]!["P"] = tabla[p.local]!["P"]! + 1;
      } else {
        // ✅ Empate REAL
        tabla[p.local]!["E"] = tabla[p.local]!["E"]! + 1;
        tabla[p.visitante]!["E"] = tabla[p.visitante]!["E"]! + 1;
        tabla[p.local]!["PTS"] = tabla[p.local]!["PTS"]! + 1;
        tabla[p.visitante]!["PTS"] = tabla[p.visitante]!["PTS"]! + 1;
      }
    }

    for (final e in tabla.keys) {
      tabla[e]!["DG"] = tabla[e]!["GF"]! - tabla[e]!["GC"]!;
    }

    return tabla;
  }

  @override
  Widget build(BuildContext context) {
    final tabla = _calcularTabla();

    final ordenada = tabla.entries.toList()
      ..sort((a, b) {
        if (b.value["PTS"] != a.value["PTS"]) {
          return b.value["PTS"]!.compareTo(a.value["PTS"]!);
        }
        if (b.value["DG"] != a.value["DG"]) {
          return b.value["DG"]!.compareTo(a.value["DG"]!);
        }
        return b.value["GF"]!.compareTo(a.value["GF"]!);
      });

    return Scaffold(
      appBar: AppBar(title: Text("Clasificación - $categoria")),
      body: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: DataTable(
          columnSpacing: 14,
          columns: const [
            DataColumn(label: Text("Equipo")),
            DataColumn(label: Text("PJ")),
            DataColumn(label: Text("G")),
            DataColumn(label: Text("E")),
            DataColumn(label: Text("P")),
            DataColumn(label: Text("GF")),
            DataColumn(label: Text("GC")),
            DataColumn(
              label: Text("DG", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            DataColumn(
              label: Text("PTS", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
          rows: ordenada.map((entry) {
            final nombre = entry.key;
            final stats = entry.value;
            final escudo = escudos[nombre];

            return DataRow(
              cells: [
                DataCell(
                  Row(
                    children: [
                      if (escudo != null)
                        CircleAvatar(
                          radius: 14,
                          backgroundImage: MemoryImage(escudo),
                        )
                      else
                        const CircleAvatar(
                          radius: 14,
                          child: Icon(Icons.shield, size: 14),
                        ),

                      const SizedBox(width: 6),

                      Text(
                        nombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(width: 6),

                      camisetaEquipo(colores[nombre] ?? Colors.black),
                    ],
                  ),
                ),

                DataCell(Text("${stats["PJ"]}")),
                DataCell(Text("${stats["G"]}")),
                DataCell(Text("${stats["E"]}")),
                DataCell(Text("${stats["P"]}")),
                DataCell(Text("${stats["GF"]}")),
                DataCell(Text("${stats["GC"]}")),
                DataCell(
                  Text(
                    "${stats["DG"]}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    "${stats["PTS"]}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PARTIDOS
// -----------------------------------------------------------------------------
class PartidosPage extends StatefulWidget {
  final String categoria;
  final List<Partido> partidos;
  final bool isAdmin;
  final Map<String, Uint8List?> escudos;
  final Map<String, Color> colores; // 👈 NUEVO
  final void Function(List<Partido>) onGuardar;

  const PartidosPage({
    super.key,
    required this.categoria,
    required this.partidos,
    required this.isAdmin,
    required this.escudos,
    required this.colores, // 👈 NUEVO
    required this.onGuardar,
  });

  @override
  State<PartidosPage> createState() => _PartidosPageState();
}

class _PartidosPageState extends State<PartidosPage> {
  late List<Partido> copia;

  final pabellones = ["No asignado", "Pabellón 1", "Pabellón 2", "Pabellón 3"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Partidos - ${widget.categoria}"),
        actions: [
          if (widget.isAdmin)
            IconButton(icon: const Icon(Icons.save), onPressed: _guardar),
        ],
      ),
      body: ListView.builder(
        itemCount: copia.length,
        itemBuilder: (_, index) {
          final p = copia[index];

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: equipoConEscudoYCamiseta(
                          nombre: p.local,
                          escudo: widget.escudos[p.local],
                          color: widget.colores[p.local] ?? Colors.black,
                        ),
                      ),
                      const Text(" vs "),
                      Expanded(
                        child: equipoConEscudoYCamiseta(
                          nombre: p.visitante,
                          escudo: widget.escudos[p.visitante],
                          color: widget.colores[p.visitante] ?? Colors.black,
                          alignRight: true,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _marcadorInput(index, true),
                      const Text(" - "),
                      _marcadorInput(index, false),
                    ],
                  ),

                  const SizedBox(height: 8),

                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: Text(_fechaTexto(p.fecha)),
                    onTap: widget.isAdmin ? () => _elegirFecha(index) : null,
                  ),
                  DropdownButtonFormField<String>(
                    value: p.pabellon ?? "No asignado",
                    decoration: const InputDecoration(
                      labelText: "Pabellón",
                      isDense: true,
                    ),
                    items: pabellones
                        .map(
                          (pab) =>
                              DropdownMenuItem(value: pab, child: Text(pab)),
                        )
                        .toList(),
                    onChanged: widget.isAdmin
                        ? (v) {
                            setState(() {
                              copia[index].pabellon = v;
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _marcadorInput(int index, bool esLocal) {
    return SizedBox(
      width: 40,
      child: TextField(
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        decoration: const InputDecoration(isDense: true),
        controller: TextEditingController(
          text: esLocal
              ? copia[index].golesLocal.toString()
              : copia[index].golesVisitante.toString(),
        ),
        onChanged: (v) {
          final n = int.tryParse(v) ?? 0;
          setState(() {
            if (esLocal) {
              copia[index].golesLocal = n;
            } else {
              copia[index].golesVisitante = n;
            }
          });
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    copia = widget.partidos.map((p) => p.copia()).toList();
  }

  String _fechaTexto(DateTime? d) {
    if (d == null) return "Fecha no asignada";
    return "${d.day.toString().padLeft(2, '0')}/"
        "${d.month.toString().padLeft(2, '0')} "
        "${d.hour.toString().padLeft(2, '0')}:"
        "${d.minute.toString().padLeft(2, '0')}";
  }

  Future<void> _elegirFecha(int i) async {
    if (!widget.isAdmin) return;

    final now = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: copia[i].fecha ?? now,
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
    );
    if (fecha == null) return;

    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(copia[i].fecha ?? now),
    );
    if (hora == null) return;

    setState(() {
      copia[i].fecha = DateTime(
        fecha.year,
        fecha.month,
        fecha.day,
        hora.hour,
        hora.minute,
      );
    });
  }

  void _guardar() {
    widget.onGuardar(copia.map((p) => p.copia()).toList());
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Partidos guardados")));
    Navigator.pop(context);
  }
}

// -----------------------------------------------------------------------------
// FASE FINAL
// -----------------------------------------------------------------------------
class FaseFinalPage extends StatefulWidget {
  final String categoria;
  final FaseFinal faseFinal;
  final bool isAdmin;
  final Map<String, Uint8List?> escudos;
  final Map<String, Color> colores;

  const FaseFinalPage({
    super.key,
    required this.categoria,
    required this.faseFinal,
    required this.isAdmin,
    required this.escudos,
    required this.colores,
  });

  @override
  State<FaseFinalPage> createState() => _FaseFinalPageState();
}

class _FaseFinalPageState extends State<FaseFinalPage> {
 // -------------------- PABELLONES --------------------
final List<String> pabellones = [
  "No asignado",
  "Pabellón 1",
  "Pabellón 2",
  "Pabellón 3",
];

// -------------------- MARCADOR --------------------
Widget _marcadorFinal(PartidoFinal p, bool esLocal) {
  return SizedBox(
    width: 40,
    child: TextField(
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      decoration: const InputDecoration(isDense: true),
      controller: TextEditingController(
        text: esLocal
            ? p.golesLocal.toString()
            : p.golesVisitante.toString(),
      ),
      onChanged: widget.isAdmin
          ? (v) {
              final n = int.tryParse(v) ?? 0;
              setState(() {
                if (esLocal) {
                  p.golesLocal = n;
                } else {
                  p.golesVisitante = n;
                }
              });
            }
          : null,
    ),
  );
}

@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text("Fase final - ${widget.categoria}"),
    ),
    body: ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: widget.faseFinal.rondas.length,
      itemBuilder: (_, index) {
        final ronda = widget.faseFinal.rondas[index];
        final esUltimaRonda =
            ronda == widget.faseFinal.rondas.last;

        final sinEmpates = ronda.partidos.every(
          (p) => p.golesLocal != p.golesVisitante,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- TÍTULO RONDA ----------
            Text(
              ronda.nombre,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // ---------- PARTIDOS ----------
            ...ronda.partidos.map((p) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: equipoConEscudoYCamiseta(
                              nombre: p.local,
                              escudo: widget.escudos[p.local],
                              color: widget.colores[p.local] ?? Colors.black,
                            ),
                          ),
                          const Text(" vs "),
                          Expanded(
                            child: equipoConEscudoYCamiseta(
                              nombre: p.visitante,
                              escudo: widget.escudos[p.visitante],
                              color:
                                  widget.colores[p.visitante] ?? Colors.black,
                              alignRight: true,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _marcadorFinal(p, true),
                          const Text(" - "),
                          _marcadorFinal(p, false),
                        ],
                      ),

                      const SizedBox(height: 8),

                      ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: Text(_fechaTexto(p.fecha)),
                        onTap:
                            widget.isAdmin ? () => _elegirFecha(p) : null,
                      ),

                      DropdownButtonFormField<String>(
                        value: p.pabellon ?? "No asignado",
                        decoration: const InputDecoration(
                          labelText: "Pabellón",
                          isDense: true,
                        ),
                        items: pabellones
                            .map(
                              (e) => DropdownMenuItem(
                                value: e,
                                child: Text(e),
                              ),
                            )
                            .toList(),
                        onChanged: widget.isAdmin
                            ? (v) {
                                setState(() {
                                  p.pabellon = v;
                                });
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),

            // ---------- BOTÓN SIGUIENTE RONDA ----------
            if (widget.isAdmin &&
                esUltimaRonda &&
                sinEmpates &&
                ronda.nombre != "Final")
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text("Generar siguiente ronda"),
                    onPressed: _recalcularRondas,
                  ),
                ),
              ),

            const SizedBox(height: 24),
          ],
        );
      },
    ),
  );
}

// -------------------- FECHA TEXTO --------------------
String _fechaTexto(DateTime? d) {
  if (d == null) return "Fecha no asignada";
  return "${d.day.toString().padLeft(2, '0')}/"
      "${d.month.toString().padLeft(2, '0')} "
      "${d.hour.toString().padLeft(2, '0')}:"
      "${d.minute.toString().padLeft(2, '0')}";
}

// -------------------- ELEGIR FECHA --------------------
Future<void> _elegirFecha(PartidoFinal p) async {
  if (!widget.isAdmin) return;

  final now = DateTime.now();
  final fecha = await showDatePicker(
    context: context,
    initialDate: p.fecha ?? now,
    firstDate: DateTime(2023),
    lastDate: DateTime(2100),
  );
  if (fecha == null) return;

  final hora = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(p.fecha ?? now),
  );
  if (hora == null) return;

  setState(() {
    p.fecha = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      hora.hour,
      hora.minute,
    );
  });
}

// -------------------- RECALCULAR RONDAS --------------------
void _recalcularRondas() {
  final rondas = widget.faseFinal.rondas;
  final ultima = rondas.last;

  if (ultima.nombre == "Final") return;

  final ganadores = ultima.partidos.map((p) => p.ganador).toList();
  if (ganadores.length < 2) return;

  final partidos = <PartidoFinal>[];
  for (int i = 0; i < ganadores.length; i += 2) {
    partidos.add(
      PartidoFinal(local: ganadores[i], visitante: ganadores[i + 1]),
    );
  }

  setState(() {
    rondas.add(
      RondaFinal(
        nombre: ganadores.length == 2
            ? "Final"
            : ganadores.length == 4
                ? "Semifinales"
                : "Cuartos",
        partidos: partidos,
      ),
    );
  });
}
}


class EditarGrupoPage extends StatefulWidget {
  final String categoria;
  final String nombreGrupo;
  final List<Equipo> equipos;
  final void Function(List<Equipo>) onGuardar;

  const EditarGrupoPage({
    super.key,
    required this.categoria,
    required this.nombreGrupo,
    required this.equipos,
    required this.onGuardar,
  });

  @override
  State<EditarGrupoPage> createState() => _EditarGrupoPageState();
}

class _EditarGrupoPageState extends State<EditarGrupoPage> {
  late List<Equipo> equiposEditados;
  final picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Editar grupo - ${widget.nombreGrupo}")),
      body: ListView.builder(
        itemCount: equiposEditados.length,
        itemBuilder: (_, index) {
          final equipo = equiposEditados[index];

          return Card(
            child: ListTile(
              leading: GestureDetector(
                onTap: () => _cambiarEscudo(index),
                child: CircleAvatar(
                  backgroundImage: equipo.escudo != null
                      ? MemoryImage(equipo.escudo!)
                      : null,
                  child: equipo.escudo == null
                      ? const Icon(Icons.shield)
                      : null,
                ),
              ),
              title: TextFormField(
                initialValue: equipo.nombre,
                decoration: const InputDecoration(
                  labelText: "Nombre del equipo",
                ),
                onChanged: (v) => equipo.nombre = v,
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _guardar,
        child: const Icon(Icons.save),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Copia segura
    equiposEditados = widget.equipos
        .map((e) => Equipo(e.nombre, e.escudo, e.color))
        .toList();
  }

  Future<void> _cambiarEscudo(int index) async {
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() {
      equiposEditados[index].escudo = bytes;
    });
  }

  void _guardar() {
    // Validar nombres
    for (final e in equiposEditados) {
      if (e.nombre.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("El nombre no puede estar vacío")),
        );
        return;
      }
    }

    widget.onGuardar(equiposEditados);
    Navigator.pop(context);
  }
}

class VerCartelPage extends StatelessWidget {
  const VerCartelPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cartel del torneo")),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Image.asset("assets/cartel.jpeg", fit: BoxFit.contain),
        ),
      ),
    );
  }
}

Future<void> _descargarCartel(BuildContext context) async {
  if (Platform.isAndroid) {
    final permiso = await Permission.storage.request();
    if (!permiso.isGranted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Permiso denegado")));
      return;
    }

    final bytes = await rootBundle.load("assets/cartel.jpeg");
    final dir = Directory("/storage/emulated/0/Download");
    final file = File("${dir.path}/cartel_torneo.jpg");

    await file.writeAsBytes(bytes.buffer.asUint8List());

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Cartel guardado en Descargas")),
    );
  }
}
