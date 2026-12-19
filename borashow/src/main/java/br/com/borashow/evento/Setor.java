package br.com.borashow.evento;

import br.com.borashow.comum.IngressosEsgotadosException;
import jakarta.persistence.*;

import java.math.BigDecimal;

@Entity
public class Setor {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    private Evento evento;

    private String nome;
    private BigDecimal preco;
    private int capacidade;
    private int vendidos;

    // Lock otimista: se duas compras alterarem o mesmo setor ao mesmo tempo, uma delas falha.
    // Guarde isso: no módulo de DynamoDB a gente resolve esse problema de outro jeito.
    @Version
    private long version;

    protected Setor() {
    }

    Setor(Evento evento, String nome, BigDecimal preco, int capacidade) {
        this.evento = evento;
        this.nome = nome;
        this.preco = preco;
        this.capacidade = capacidade;
    }

    public void vender(int quantidade) {
        if (quantidade > disponiveis()) {
            throw new IngressosEsgotadosException(nome, disponiveis());
        }
        vendidos += quantidade;
    }

    public int disponiveis() { return capacidade - vendidos; }

    public Long getId() { return id; }
    public Evento getEvento() { return evento; }
    public String getNome() { return nome; }
    public BigDecimal getPreco() { return preco; }
    public int getCapacidade() { return capacidade; }
    public int getVendidos() { return vendidos; }
}
