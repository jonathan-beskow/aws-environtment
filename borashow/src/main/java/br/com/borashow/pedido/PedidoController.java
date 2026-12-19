package br.com.borashow.pedido;

import br.com.borashow.comum.NaoEncontradoException;
import br.com.borashow.evento.SetorRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * v0: a compra é síncrona. O cliente espera tudo acontecer (estoque, gravação...) antes de receber a resposta.
 * No pico de um show grande isso vira gargalo. Guarde essa dor: o módulo de SQS resolve.
 */
@RestController
@RequestMapping("/pedidos")
public class PedidoController {

    private final SetorRepository setores;
    private final PedidoRepository pedidos;

    public PedidoController(SetorRepository setores, PedidoRepository pedidos) {
        this.setores = setores;
        this.pedidos = pedidos;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @Transactional
    public PedidoResponse comprar(@RequestBody @Valid NovoPedido req) {
        var setor = setores.findById(req.setorId())
                .orElseThrow(() -> new NaoEncontradoException("Setor", req.setorId()));
        setor.vender(req.quantidade());
        return PedidoResponse.de(pedidos.save(new Pedido(setor, req.clienteEmail(), req.quantidade())));
    }

    @GetMapping("/{id}")
    @Transactional(readOnly = true)
    public PedidoResponse buscar(@PathVariable Long id) {
        return pedidos.findById(id).map(PedidoResponse::de)
                .orElseThrow(() -> new NaoEncontradoException("Pedido", id));
    }

    public record NovoPedido(@NotNull Long setorId, @NotBlank @Email String clienteEmail,
                             @Min(1) @Max(6) int quantidade) {
    }

    public record PedidoResponse(Long id, Long setorId, String clienteEmail, int quantidade,
                                 BigDecimal valorTotal, Pedido.Status status, LocalDateTime criadoEm) {
        static PedidoResponse de(Pedido p) {
            return new PedidoResponse(p.getId(), p.getSetor().getId(), p.getClienteEmail(), p.getQuantidade(),
                    p.getValorTotal(), p.getStatus(), p.getCriadoEm());
        }
    }
}
