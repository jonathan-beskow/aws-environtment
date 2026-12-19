package br.com.borashow;

import br.com.borashow.comum.IngressosEsgotadosException;
import br.com.borashow.evento.EventoController;
import br.com.borashow.pedido.PedidoController;
import br.com.borashow.pedido.PedidoController.NovoPedido;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@Import(TestcontainersConfiguration.class)
@SpringBootTest
class CompraDeIngressosTest {

    // Dados do V2__dados_exemplo.sql: setor 1 = Pista (R$ 250, 100 lugares), setor 3 = Camarote (R$ 900, 5 lugares)
    private static final long PISTA = 1L;
    private static final long CAMAROTE = 3L;

    @Autowired PedidoController pedidos;
    @Autowired EventoController eventos;

    @Test
    void comprarDescontaDoEstoqueECalculaOTotal() {
        int antes = disponiveis(PISTA);

        var pedido = pedidos.comprar(new NovoPedido(PISTA, "fa@borashow.com.br", 2));

        assertThat(pedido.valorTotal()).isEqualByComparingTo(new BigDecimal("500.00"));
        assertThat(disponiveis(PISTA)).isEqualTo(antes - 2);
    }

    @Test
    void naoVendeMaisDoQueACapacidade() {
        pedidos.comprar(new NovoPedido(CAMAROTE, "vip@borashow.com.br", 5));

        assertThatThrownBy(() -> pedidos.comprar(new NovoPedido(CAMAROTE, "atrasado@borashow.com.br", 1)))
                .isInstanceOf(IngressosEsgotadosException.class);
    }

    private int disponiveis(long setorId) {
        return eventos.buscar(1L).setores().stream()
                .filter(s -> s.id() == setorId).findFirst().orElseThrow().disponiveis();
    }
}
