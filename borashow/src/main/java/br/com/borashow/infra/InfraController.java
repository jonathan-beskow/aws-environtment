package br.com.borashow.infra;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import software.amazon.awssdk.services.sts.StsClient;

@RestController
@RequestMapping("/infra")
public class InfraController {

    private final StsClient sts;

    public InfraController(StsClient stsClient) {
        this.sts = stsClient;
    }

    @GetMapping("/quem-sou-eu")
    public QuemSouEu quemSouEu() {
        var eu = sts.getCallerIdentity();
        return new QuemSouEu(eu.account(), eu.arn());
    }

    public record QuemSouEu(String conta, String arn) {
    }
}