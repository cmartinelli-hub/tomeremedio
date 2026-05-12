import 'package:flutter/material.dart';

class BotaoGigante extends StatelessWidget {
  final String texto;
  final IconData? icone;
  final VoidCallback? onPressed;
  final Color? cor;
  final double altura;
  final double largura;
  final bool carregando;
  final Color? corTexto;

  const BotaoGigante({
    super.key,
    required this.texto,
    this.icone,
    this.onPressed,
    this.cor,
    this.altura = 80,
    this.largura = double.infinity,
    this.carregando = false,
    this.corTexto,
  });

  @override
  Widget build(BuildContext context) {
    final corFinal = cor ?? Theme.of(context).primaryColor;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: altura,
        maxWidth: largura,
      ),
      child: ElevatedButton(
        onPressed: carregando ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: corFinal,
          foregroundColor: corTexto ?? Colors.white,
          disabledBackgroundColor: corFinal.withAlpha(128),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        ),
        child: carregando
            ? const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 4,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icone != null) ...[
                    Icon(icone, size: 36),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: Text(
                      texto,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class BotaoGiganteCircular extends StatelessWidget {
  final IconData icone;
  final VoidCallback? onPressed;
  final Color? cor;
  final double tamanho;

  const BotaoGiganteCircular({
    super.key,
    required this.icone,
    this.onPressed,
    this.cor,
    this.tamanho = 80,
  });

  @override
  Widget build(BuildContext context) {
    final corFinal = cor ?? Theme.of(context).primaryColor;

    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: corFinal,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          elevation: 4,
          padding: EdgeInsets.zero,
        ),
        child: Icon(icone, size: tamanho * 0.5),
      ),
    );
  }
}
