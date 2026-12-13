# Publicar no GitHub

Instale o Git for Windows, se necessario: https://git-scm.com/download/win

Abra PUBLICAR.bat na pasta que contem project.godot. O script clona a branch main em uma pasta temporaria, copia os arquivos do projeto, mostra as mudancas e solicita confirmacao antes de enviar. O historico remoto e preservado; arquivos remotos ausentes na pasta local nao sao apagados automaticamente. Se solicitado, autentique-se com sua conta GitHub. Em caso de falha, a copia temporaria e mantida. O script nunca usa push --force.

O repositorio e publico: confira a licenca dos assets e se existem dados privados antes de confirmar. O script exclui caches, arquivos compactados, arquivos .env e chaves comuns, mas isso nao substitui a revisao.

Destino oficial: https://github.com/SrTristeSad/Dead-Harvest-2 (main).
