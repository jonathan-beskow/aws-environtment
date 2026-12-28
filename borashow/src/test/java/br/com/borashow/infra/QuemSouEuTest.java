package br.com.borashow.infra;

import org.junit.jupiter.api.Test;
import software.amazon.awssdk.services.sts.StsClient;

import static org.assertj.core.api.Assertions.assertThat;

class QuemSouEuTest {

    @Test
    void falaComOEmulador() {
        try (var sts = StsClient.create()) {
            var eu = sts.getCallerIdentity();
            System.out.println("ARN = " + eu.arn());
            assertThat(eu.account()).isEqualTo("000000000000");
        }
    }
}
