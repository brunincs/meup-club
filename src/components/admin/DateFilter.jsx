// ============================================
// COMPONENTE: Filtro de Período para Admin
// Reutilizável em todas as páginas do admin
// ============================================

import { useMemo } from 'react'

// Opções de período
const PERIODOS = [
  { id: 'hoje', label: 'Hoje' },
  { id: 'ontem', label: 'Ontem' },
  { id: 'semana', label: 'Esta semana' },
  { id: 'mes', label: 'Este mês' },
  { id: 'mes-passado', label: 'Mês passado' },
  { id: 'tudo', label: 'Tudo' }
]

/**
 * Hook para calcular datas baseado no período selecionado
 * @param {string} periodo - ID do período (hoje, ontem, semana, mes, mes-passado, tudo)
 * @returns {{ inicio: string, fim: string }} - Datas ISO
 */
export function useDateFilter(periodo) {
  return useMemo(() => {
    const hoje = new Date()
    hoje.setHours(23, 59, 59, 999)

    let inicio, fim

    switch (periodo) {
      case 'hoje':
        inicio = new Date(hoje)
        inicio.setHours(0, 0, 0, 0)
        fim = hoje
        break

      case 'ontem':
        inicio = new Date(hoje)
        inicio.setDate(inicio.getDate() - 1)
        inicio.setHours(0, 0, 0, 0)
        fim = new Date(hoje)
        fim.setDate(fim.getDate() - 1)
        fim.setHours(23, 59, 59, 999)
        break

      case 'semana':
        inicio = new Date(hoje)
        inicio.setDate(inicio.getDate() - inicio.getDay()) // Domingo
        inicio.setHours(0, 0, 0, 0)
        fim = hoje
        break

      case 'mes':
        inicio = new Date(hoje.getFullYear(), hoje.getMonth(), 1)
        fim = new Date(hoje.getFullYear(), hoje.getMonth() + 1, 0, 23, 59, 59)
        break

      case 'mes-passado':
        inicio = new Date(hoje.getFullYear(), hoje.getMonth() - 1, 1)
        fim = new Date(hoje.getFullYear(), hoje.getMonth(), 0, 23, 59, 59)
        break

      case 'tudo':
      default:
        inicio = new Date('2024-01-01')
        fim = hoje
    }

    return {
      inicio: inicio.toISOString(),
      fim: fim.toISOString(),
      inicioDate: inicio,
      fimDate: fim
    }
  }, [periodo])
}

/**
 * Componente visual do filtro de período
 */
export function DateFilter({ periodo, setPeriodo, opcoes = PERIODOS }) {
  return (
    <div className="flex flex-wrap gap-2">
      {opcoes.map(p => (
        <button
          key={p.id}
          onClick={() => setPeriodo(p.id)}
          className={`px-3 py-1.5 rounded-lg text-xs font-heading font-medium transition-all ${
            periodo === p.id
              ? 'bg-deep-purple text-white'
              : 'bg-ice-white text-graphite/70 hover:text-graphite hover:bg-dusty-rose/10'
          }`}
        >
          {p.label}
        </button>
      ))}
    </div>
  )
}

/**
 * Filtra array por data
 * @param {Array} items - Array de itens com campo de data
 * @param {string} campo - Nome do campo de data (created_at, processed_at, etc)
 * @param {{ inicio: string, fim: string }} datas - Datas do filtro
 */
export function filterByDate(items, campo, datas) {
  if (!items || !datas) return items

  const inicio = new Date(datas.inicio)
  const fim = new Date(datas.fim)

  return items.filter(item => {
    const data = new Date(item[campo])
    return data >= inicio && data <= fim
  })
}

export { PERIODOS }
export default DateFilter
