package br.com.borashow.infra;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.services.sts.StsClient;

@Configuration
public class AwsConfig {

    @Bean
    StsClient stsClient() {
        return StsClient.create();
    }
}