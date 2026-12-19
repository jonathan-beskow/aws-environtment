package br.com.borashow.evento;

import jakarta.persistence.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
public class Evento {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String nome;
    private String artista;
    private String local;
    private LocalDateTime dataHora;

    @OneToMany(mappedBy = "evento", cascade = CascadeType.ALL)
    @OrderBy("preco")
    private List<Setor> setores = new ArrayList<>();

    protected Evento() {
    }

    public Evento(String nome, String artista, String local, LocalDateTime dataHora) {
        this.nome = nome;
        this.artista = artista;
        this.local = local;
        this.dataHora = dataHora;
    }

    public Setor adicionarSetor(String nome, BigDecimal preco, int capacidade) {
        var setor = new Setor(this, nome, preco, capacidade);
        setores.add(setor);
        return setor;
    }

    public Long getId() { return id; }
    public String getNome() { return nome; }
    public String getArtista() { return artista; }
    public String getLocal() { return local; }
    public LocalDateTime getDataHora() { return dataHora; }
    public List<Setor> getSetores() { return setores; }
}
