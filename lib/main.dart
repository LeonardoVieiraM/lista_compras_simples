import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MeuApp());
}

class MeuApp extends StatelessWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista de Compras',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const PaginaInicial(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class PaginaInicial extends StatefulWidget {
  const PaginaInicial({super.key});

  @override
  State<PaginaInicial> createState() => _PaginaInicialState();
}

class _PaginaInicialState extends State<PaginaInicial> with SingleTickerProviderStateMixin {
  List<ItemCompra> itensCompra = [];
  TextEditingController controladorTexto = TextEditingController();
  TextEditingController controladorBusca = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  String _termoBusca = '';
  String _categoriaFiltro = 'Todas';
  bool _mostrarApenasNaoComprados = false;
  String _categoriaSelecionada = 'Outros';

  final List<String> categorias = [
    'Todas',
    'Hortifruti',
    'Padaria',
    'Açougue',
    'Laticínios',
    'Limpeza',
    'Bebidas',
    'Mercearia',
    'Outros'
  ];

  @override
  void initState() {
    super.initState();
    _carregarDados();
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  Future<void> _carregarDados() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listaSalva = prefs.getStringList('lista_compras');
      
      if (listaSalva != null && listaSalva.isNotEmpty) {
        setState(() {
          itensCompra = listaSalva.map((itemString) {
            final partes = itemString.split('|');
            return ItemCompra(
              nome: partes[0],
              categoria: partes.length > 1 ? partes[1] : 'Outros',
              comprado: partes.length > 2 ? partes[2] == 'true' : false,
            );
          }).toList();
        });
      }
    } catch (e) {
      print('Erro ao carregar dados: $e');
    }
  }

  Future<void> _salvarDados() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listaParaSalvar = itensCompra.map((item) {
        return '${item.nome}|${item.categoria}|${item.comprado}';
      }).toList();
      
      await prefs.setStringList('lista_compras', listaParaSalvar);
    } catch (e) {
      print('Erro ao salvar dados: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final itensFiltrados = itensCompra.where((item) {
      final correspondeBusca = item.nome.toLowerCase().contains(_termoBusca.toLowerCase());
      final correspondeCategoria = _categoriaFiltro == 'Todas' || item.categoria == _categoriaFiltro;
      final correspondeEstado = !_mostrarApenasNaoComprados || !item.comprado;
      
      return correspondeBusca && correspondeCategoria && correspondeEstado;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minha Lista de Compras'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.share),
            tooltip: 'Compartilhar lista',
            onSelected: (valor) {
              if (valor == 'compartilhar') {
                _compartilharLista();
              } else if (valor == 'copiar') {
                _copiarParaAreaTransferencia();
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'compartilhar',
                child: Row(
                  children: [
                    Icon(Icons.share),
                    SizedBox(width: 8),
                    Text('Compartilhar Lista'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'copiar',
                child: Row(
                  children: [
                    Icon(Icons.content_copy),
                    SizedBox(width: 8),
                    Text('Copiar para Área de Transferência'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: limparLista,
            tooltip: 'Limpar lista',
          ),
        ],
      ),
      
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: controladorBusca,
                  decoration: const InputDecoration(
                    hintText: 'Buscar itens...',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (valor) {
                    setState(() {
                      _termoBusca = valor;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _categoriaFiltro,
                        items: categorias.map((categoria) {
                          return DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          );
                        }).toList(),
                        onChanged: (novaCategoria) {
                          setState(() {
                            _categoriaFiltro = novaCategoria!;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Filtrar por Categoria',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilterChip(
                      label: const Text('Não comprados'),
                      selected: _mostrarApenasNaoComprados,
                      onSelected: (selecionado) {
                        setState(() {
                          _mostrarApenasNaoComprados = selecionado;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controladorTexto,
                    decoration: const InputDecoration(
                      hintText: 'Digite um item para comprar...',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.add_shopping_cart),
                    ),
                    onSubmitted: (texto) => adicionarItem(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _categoriaSelecionada,
                    items: categorias.where((cat) => cat != 'Todas').map((categoria) {
                      return DropdownMenuItem(
                        value: categoria,
                        child: Text(categoria),
                      );
                    }).toList(),
                    onChanged: (novaCategoria) {
                      setState(() {
                        _categoriaSelecionada = novaCategoria!;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: adicionarItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          
          if (itensCompra.isNotEmpty)
            FadeTransition(
              opacity: _fadeAnimation,
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _criarEstatistica(
                      'Total', 
                      '${itensCompra.length}', 
                      Icons.list, 
                      Colors.blue
                    ),
                    _criarEstatistica(
                      'Comprados', 
                      '${itensCompra.where((item) => item.comprado).length}', 
                      Icons.check_circle, 
                      Colors.green
                    ),
                    _criarEstatistica(
                      'Restantes', 
                      '${itensCompra.where((item) => !item.comprado).length}', 
                      Icons.pending, 
                      Colors.orange
                    ),
                  ],
                ),
              ),
            ),
          
          Expanded(
            child: itensFiltrados.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          itensCompra.isEmpty ? Icons.shopping_cart_outlined : Icons.search_off, 
                          size: 64, 
                          color: Colors.grey[400]
                        ),
                        const SizedBox(height: 16),
                        Text(
                          itensCompra.isEmpty ? 'Sua lista está vazia!' : 'Nenhum item encontrado!',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          itensCompra.isEmpty 
                            ? 'Adicione itens para começar suas compras' 
                            : 'Tente ajustar os filtros ou adicionar novos itens',
                          style: const TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: itensFiltrados.length,
                    itemBuilder: (context, indice) {
                      final item = itensFiltrados[indice];
                      final indiceOriginal = itensCompra.indexOf(item);
                      
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: ListTile(
                          leading: Checkbox(
                            value: item.comprado,
                            onChanged: (valor) => marcarComoComprado(indiceOriginal, valor ?? false),
                          ),
                          title: Text(
                            item.nome,
                            style: TextStyle(
                              decoration: item.comprado ? TextDecoration.lineThrough : null,
                              color: item.comprado ? Colors.grey : Colors.black,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            item.categoria,
                            style: TextStyle(
                              color: item.comprado ? Colors.grey : Colors.blue[700],
                              fontSize: 12,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _obterCorCategoria(item.categoria).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  item.categoria,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: _obterCorCategoria(item.categoria),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => mostrarConfirmacaoRemocao(indiceOriginal),
                              ),
                            ],
                          ),
                          tileColor: item.comprado ? Colors.green[50] : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _criarEstatistica(String titulo, String valor, IconData icone, Color cor) {
    return Column(
      children: [
        Icon(icone, color: cor, size: 24),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cor),
        ),
        Text(titulo, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Color _obterCorCategoria(String categoria) {
    switch (categoria) {
      case 'Hortifruti': return Colors.green;
      case 'Padaria': return Colors.orange;
      case 'Açougue': return Colors.red;
      case 'Laticínios': return Colors.yellow[700]!;
      case 'Limpeza': return Colors.blue;
      case 'Bebidas': return Colors.purple;
      case 'Mercearia': return Colors.brown;
      default: return Colors.grey;
    }
  }

  void adicionarItem() {
    String novoItem = controladorTexto.text.trim();
    
    if (novoItem.isNotEmpty) {
      if (itensCompra.any((item) => item.nome.toLowerCase() == novoItem.toLowerCase())) {
        _mostrarMensagem('Este item já está na sua lista!');
        return;
      }
      
      setState(() {
        itensCompra.add(ItemCompra(
          nome: novoItem,
          categoria: _categoriaSelecionada,
          comprado: false,
        ));
        controladorTexto.clear();
      });
      
      _salvarDados();
      _mostrarMensagem('Item "$novoItem" adicionado na categoria $_categoriaSelecionada!');
    }
  }

  void removerItem(int indice) {
    String itemRemovido = itensCompra[indice].nome;
    setState(() {
      itensCompra.removeAt(indice);
    });
    _salvarDados();
    _mostrarMensagem('Item "$itemRemovido" removido!');
  }

  void marcarComoComprado(int indice, bool comprado) {
    setState(() {
      itensCompra[indice].comprado = comprado;
    });
    
    _salvarDados();
    String mensagem = comprado ? 'Item comprado!' : 'Item desmarcado!';
    _mostrarMensagem(mensagem);
  }

  void limparLista() {
    if (itensCompra.isEmpty) return;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Limpar Lista'),
          content: const Text('Tem certeza que deseja remover todos os itens?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  itensCompra.clear();
                });
                _salvarDados();
                Navigator.of(context).pop();
                _mostrarMensagem('Lista limpa!');
              },
              child: const Text('Limpar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void mostrarConfirmacaoRemocao(int indice) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remover Item'),
          content: Text('Remover "${itensCompra[indice].nome}" da lista?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                removerItem(indice);
                Navigator.of(context).pop();
              },
              child: const Text('Remover', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _compartilharLista() {
    if (itensCompra.isEmpty) {
      _mostrarMensagem('A lista está vazia!');
      return;
    }
    
    final textoCompartilhamento = _gerarTextoCompartilhamento();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Compartilhar Lista'),
        content: SingleChildScrollView(
          child: Text(textoCompartilhamento),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
          ElevatedButton(
            onPressed: () {
              _copiarParaAreaTransferencia();
              Navigator.of(context).pop();
            },
            child: const Text('Copiar'),
          ),
        ],
      ),
    );
  }

  void _copiarParaAreaTransferencia() {
    if (itensCompra.isEmpty) {
      _mostrarMensagem('A lista está vazia!');
      return;
    }
    
    final texto = _gerarTextoCompartilhamento();
    
    Clipboard.setData(ClipboardData(text: texto));
    
    _mostrarMensagem('Lista copiada para área de transferência!');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Texto Copiado'),
        content: SingleChildScrollView(
          child: Text(
            "O seguinte texto foi copiado para a área de transferência:\n\n$texto",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _gerarTextoCompartilhamento() {
    final itensNaoComprados = itensCompra.where((item) => !item.comprado).toList();
    final itensComprados = itensCompra.where((item) => item.comprado).toList();
    
    String textoCompartilhamento = 'Minha Lista de Compras\n\n';
    
    if (itensNaoComprados.isNotEmpty) {
      textoCompartilhamento += 'A Comprar:\n';
      for (var item in itensNaoComprados) {
        textoCompartilhamento += '• ${item.nome} (${item.categoria})\n';
      }
      textoCompartilhamento += '\n';
    }
    
    if (itensComprados.isNotEmpty) {
      textoCompartilhamento += 'Já Comprados:\n';
      for (var item in itensComprados) {
        textoCompartilhamento += '• ${item.nome} (${item.categoria})\n';
      }
    }
    
    textoCompartilhamento += '\n---\nTotal: ${itensCompra.length} itens | ';
    textoCompartilhamento += 'Comprados: ${itensComprados.length} | ';
    textoCompartilhamento += 'Restantes: ${itensNaoComprados.length}';
    
    return textoCompartilhamento;
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    controladorTexto.dispose();
    controladorBusca.dispose();
    super.dispose();
  }
}

class ItemCompra {
  final String nome;
  final String categoria;
  bool comprado;

  ItemCompra({
    required this.nome,
    required this.categoria,
    required this.comprado,
  });
}