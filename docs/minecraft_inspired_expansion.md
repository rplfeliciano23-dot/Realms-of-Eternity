# Expansão sandbox do WILD FRONTIER 2D

Esta etapa adapta conceitos gerais de jogos sandbox sem reutilizar código, marcas, modelos, texturas, sons ou personagens de Minecraft.

## Calendário e clima
- Quatro estações em ciclo: primavera, verão, outono e inverno.
- Duração configurável por estação.
- Clima sazonal: céu limpo, nublado, chuva, tempestade e neve.
- Temperatura estimada por bioma e estação.
- Estado determinístico e serializável para salvamento.
- Sinais para conectar calendário, efeitos visuais, agricultura e sobrevivência.

API: WFClimateSystem.new(world_seed), advance_day(), season(), is_raining(), is_snowing(), temperature_for_biome(biome), to_save() e load_save(data).

## Armazenamento
- Baús/depósitos identificados por ID.
- Capacidade limitada em slots e pilhas compatíveis com o inventário.
- Depósito e retirada transacionais: itens não desaparecem se faltar espaço.
- Salvamento e restauração dos recipientes.

API: WFStorageSystem.new(), create_storage(slot_capacity, storage_id), deposit(), withdraw(), count(), to_save() e load_save(data).

## Integração visual pendente
1. Renderizar chuva/neve e alterar iluminação conforme clima.
2. Avançar o calendário junto ao relógio dia/noite e ao descanso.
3. Passar is_raining() para o avanço diário da fazenda.
4. Aplicar temperatura a roupas, abrigo, fogueira e necessidades.
5. Criar cenas de baú e armário com interface de transferência.

Os sistemas são módulos independentes. Eles não alteram o relógio ou as culturas automaticamente até a integração visual e de gameplay ser validada.
