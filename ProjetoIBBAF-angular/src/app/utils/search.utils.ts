/**
 * Utilitários compartilhados de busca
 * Reutilizado em CRUD e Visualização
 */

export class SearchUtils {
  /**
   * Normaliza texto: remove acentos, caracteres especiais e converte para minúsculas
   * Exemplo: "João Música!" → "joao musica"
   */
  static normalizarTexto(texto: string): string {
    return texto
      ?.normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[^\w\s]/gi, '')
      .toLowerCase();
  }

  /**
   * Filtra um array de objetos por termo de busca
   * Prioriza resultados que começam com o termo, depois que contêm em qualquer lugar
   * Busca tanto no nome quanto na letra
   *
   * @param musicas Array de músicas a filtrar
   * @param searchTerm Termo de busca
   * @returns Array filtrado e ordenado por relevância
   */
  static filtrarMusicas(musicas: any[], searchTerm: string): any[] {
    const termo = searchTerm.trim();

    if (!termo) {
      return [...musicas];
    }

    const termoNormalizado = this.normalizarTexto(termo);

    // Músicas que começam com o termo (maior prioridade)
    const musicasQueComecam = musicas.filter(musica =>
      this.normalizarTexto(musica.nome).startsWith(termoNormalizado)
    );

    // Músicas que contêm o termo em qualquer lugar
    const musicasQueContem = musicas.filter(musica =>
      !this.normalizarTexto(musica.nome).startsWith(termoNormalizado) &&
      (
        this.normalizarTexto(musica.nome).includes(termoNormalizado) ||
        this.normalizarTexto(musica.letra).includes(termoNormalizado)
      )
    );

    return [
      ...musicasQueComecam,
      ...musicasQueContem
    ];
  }
}
