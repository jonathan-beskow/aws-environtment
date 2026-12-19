package br.com.borashow;

import org.springframework.boot.SpringApplication;

public class TestBorashowApplication {

	public static void main(String[] args) {
		SpringApplication.from(BorashowApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
