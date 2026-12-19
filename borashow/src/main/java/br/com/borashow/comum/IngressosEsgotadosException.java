package br.com.borashow.comum;

public class IngressosEsgotadosException extends RuntimeException {
    public IngressosEsgotadosException(String setor, int disponiveis) {
        super("Setor " + setor + " sem ingressos suficientes (disponíveis: " + disponiveis + ")");
    }
}
