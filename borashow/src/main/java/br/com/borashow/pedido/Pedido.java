package br.com.borashow.pedido;

import br.com.borashow.evento.Setor;
import jakarta.persistence.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
public class Pedido {

    public enum Status { CONFIRMADO }

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    private Setor setor;

    private String clienteEmail;
    private int quantidade;
    private BigDecimal valorTotal;

    @Enumerated(EnumType.STRING)
    private Status status;

    private LocalDateTime criadoEm;

    protected Pedido() {
    }

    public Pedido(Setor setor, String clienteEmail, int quantidade) {
        this.setor = setor;
        this.clienteEmail = clienteEmail;
        this.quantidade = quantidade;
        this.valorTotal = setor.getPreco().multiply(BigDecimal.valueOf(quantidade));
        this.status = Status.CONFIRMADO;
        this.criadoEm = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Setor getSetor() { return setor; }
    public String getClienteEmail() { return clienteEmail; }
    public int getQuantidade() { return quantidade; }
    public BigDecimal getValorTotal() { return valorTotal; }
    public Status getStatus() { return status; }
    public LocalDateTime getCriadoEm() { return criadoEm; }
}
