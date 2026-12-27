import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';

class CadastroClienteScreen extends StatefulWidget {
  @override
  CadastroClienteScreenState createState() => CadastroClienteScreenState();
}

class CadastroClienteScreenState extends State<CadastroClienteScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _cpfCnpjController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _enderecoController = TextEditingController();
  final TextEditingController _cidadeController = TextEditingController();
  final TextEditingController _estadoController = TextEditingController();

  void _salvarCadastro() {
    if (_formKey.currentState!.validate()) {
      // Salvar os dados
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.clienteCadastradoComSucesso', fallback: 'Cliente cadastrado com sucesso!'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('interface.cadastroDeClienteAlternativo', fallback: 'Cadastro de Cliente'))),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.nome)],
                controller: _nomeController,
                decoration: InputDecoration(labelText: context.t('interface.nomeCompleto', fallback: 'Nome Completo')),
                validator: (value) => value!.isEmpty ? 'Digite o nome' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.documento)],
                controller: _cpfCnpjController,
                decoration: InputDecoration(labelText: 'CPF/CNPJ'),
                keyboardType: TextInputType.number,
                validator: (value) => value!.isEmpty ? 'Digite o CPF/CNPJ' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.telefone)],
                controller: _telefoneController,
                decoration: InputDecoration(labelText: context.t('interface.telefone', fallback: 'Telefone')),
                keyboardType: TextInputType.phone,
                validator: (value) => value!.isEmpty ? 'Digite o telefone' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.email)],
                controller: _emailController,
                decoration: InputDecoration(labelText: 'E-mail'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) =>
                value!.isEmpty || !value.contains('@') ? 'E-mail inválido' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(500)],
                controller: _enderecoController,
                decoration: InputDecoration(labelText: context.t('interface.endereco', fallback: 'Endereço')),
                validator: (value) => value!.isEmpty ? 'Digite o endereço' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(100)],
                controller: _cidadeController,
                decoration: InputDecoration(labelText: context.t('interface.cidade', fallback: 'Cidade')),
                validator: (value) => value!.isEmpty ? 'Digite a cidade' : null,
              ),
              TextFormField(
                inputFormatters: [const LimiteEntrada(80)],
                controller: _estadoController,
                decoration: InputDecoration(labelText: context.t('interface.estado', fallback: 'Estado')),
                validator: (value) => value!.isEmpty ? 'Digite o estado' : null,
              ),
              SizedBox(height: 28),
              ElevatedButton(
                onPressed: _salvarCadastro,
                child: Text(context.t('interface.salvarCadastro', fallback: 'Salvar Cadastro')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
