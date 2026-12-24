import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MusicasService } from '../musicas';
import { Header } from '../header/header';
import { RouterLink } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { SearchUtils } from '../utils/search.utils';

@Component({
  selector: 'app-visualizar-musicas',
  standalone: true,
  imports: [CommonModule, Header, RouterLink, FormsModule],
  templateUrl: './visualizar-musicas.html',
  styleUrls: ['./visualizar-musicas.css']
})
export class VisualizarMusicas implements OnInit {
  musicasAgrupadas: { [key: string]: any[] } = {};
  musicasAgrupadasFiltradas: { [key: string]: any[] } = {};
  letrasDoAlfabeto = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');
  searchTerm: string = '';
  todasAsMusicas: any[] = [];

  constructor(private musicasService: MusicasService) { }

  ngOnInit() {
    this.carregarMusicas();
  }

  carregarMusicas() {
    this.letrasDoAlfabeto.forEach(letra => {
      this.musicasService.getMusicasPorLetra(letra).subscribe({
        next: (data: any) => {
          this.musicasAgrupadas[letra] = data as any[];
          this.todasAsMusicas = [...this.todasAsMusicas, ...data];
          this.filtrarMusicas();
        },
        error: (err: any) => {
          console.error(`Erro ao carregar músicas para a letra ${letra}`, err);
          this.musicasAgrupadas[letra] = [];
        }
      });
    });
  }

  filtrarMusicas() {
    if (!this.searchTerm.trim()) {
      this.musicasAgrupadasFiltradas = { ...this.musicasAgrupadas };
      return;
    }

    const musicasFiltradas = SearchUtils.filtrarMusicas(this.todasAsMusicas, this.searchTerm);

    this.musicasAgrupadasFiltradas = {};
    this.letrasDoAlfabeto.forEach(letra => {
      this.musicasAgrupadasFiltradas[letra] = musicasFiltradas.filter(m => 
        m.nome.charAt(0).toUpperCase() === letra
      );
    });
  }

  temMusicas(letras: { [key: string]: any[] }) {
    return Object.keys(letras).some(key => letras[key].length > 0);
  }
}