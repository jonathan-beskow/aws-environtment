package br.com.borashow;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

import br.com.borashow.infra.InfraController;

@Import(TestcontainersConfiguration.class)
@SpringBootTest
public class InfraControllerTest {

    @Autowired
    InfraController infra;

    @Test
    void mostraAContaDoEmulador() {
        assertEquals("000000000000", infra.quemSouEu().conta());

    }

}
