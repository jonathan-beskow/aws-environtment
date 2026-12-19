package br.com.borashow.evento;

import br.com.borashow.comum.NaoEncontradoException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@RestController
@RequestMapping("/eventos")
public class EventoController {

    private final EventoRepository eventos;

    public EventoController(EventoRepository eventos) {
        this.eventos = eventos;
    }

    @GetMapping
    @Transactional(readOnly = true)
    public List<EventoResponse> listar() {
        return eventos.findAll().stream().map(EventoResponse::de).toList();
    }

    @GetMapping("/{id}")
    @Transactional(readOnly = true)
    public EventoResponse buscar(@PathVariable Long id) {
        return eventos.findById(id).map(EventoResponse::de)
                .orElseThrow(() -> new NaoEncontradoException("Evento", id));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional
    public EventoResponse criar(@RequestBody @Valid NovoEvento req) {
        var evento = new Evento(req.nome(), req.artista(), req.local(), req.dataHora());
        req.setores().forEach(s -> evento.adicionarSetor(s.nome(), s.preco(), s.capacidade()));
        return EventoResponse.de(eventos.save(evento));
    }

    public record NovoSetor(@NotBlank String nome, @NotNull @Positive BigDecimal preco, @Positive int capacidade) {
    }

    public record NovoEvento(@NotBlank String nome, @NotBlank String artista, @NotBlank String local,
                             @NotNull @Future LocalDateTime dataHora, @NotEmpty List<@Valid NovoSetor> setores) {
    }

    public record SetorResponse(Long id, String nome, BigDecimal preco, int disponiveis) {
        static SetorResponse de(Setor s) {
            return new SetorResponse(s.getId(), s.getNome(), s.getPreco(), s.disponiveis());
        }
    }

    public record EventoResponse(Long id, String nome, String artista, String local, LocalDateTime dataHora,
                                 List<SetorResponse> setores) {
        static EventoResponse de(Evento e) {
            return new EventoResponse(e.getId(), e.getNome(), e.getArtista(), e.getLocal(), e.getDataHora(),
                    e.getSetores().stream().map(SetorResponse::de).toList());
        }
    }
}
