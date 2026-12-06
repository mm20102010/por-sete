import Foundation
import Combine
import SwiftUI

@MainActor final class WatchSettings: ObservableObject {
    @AppStorage("porSete.watch.answerMode") private var modeRaw = WatchAnswerMode.truncate.rawValue
    @AppStorage("porSete.watch.minimumDecimals") private var minimumStored = 5
    @AppStorage("porSete.watch.difficulty") private var difficultyRaw = WatchDifficulty.beginner.rawValue
    @AppStorage("porSete.watch.language") private var languageRaw = WatchLanguage.auto.rawValue

    var answerMode: WatchAnswerMode { get { WatchAnswerMode(rawValue: modeRaw) ?? .truncate } set { modeRaw = newValue.rawValue; objectWillChange.send() } }
    var minimumDecimals: Int { get { min(10,max(0,minimumStored)) } set { minimumStored=min(10,max(0,newValue)); objectWillChange.send() } }
    var difficulty: WatchDifficulty { get { WatchDifficulty(rawValue:difficultyRaw) ?? .beginner } set { difficultyRaw=newValue.rawValue; objectWillChange.send() } }
    var languageMode: WatchLanguage { get { WatchLanguage(rawValue:languageRaw) ?? .auto } set { languageRaw=newValue.rawValue; objectWillChange.send() } }
    var language: WatchLanguage { languageMode.resolved }

    func text(_ key:String)->String { L10n.value(key, language: language) }
    func modeName(_ mode:WatchAnswerMode)->String { text(mode == .truncate ? "truncate" : "round") }
    func difficultyName(_ value:WatchDifficulty)->String { text(value.rawValue) }
}

enum L10n {
    static let table:[String:[WatchLanguage:String]] = [
        "start":[.ptBR:"Começar jogo",.en:"Start game",.es:"Comenzar juego",.ja:"ゲーム開始",.zhHans:"开始游戏",.zhHant:"開始遊戲",.ko:"게임 시작",.de:"Spiel starten",.fr:"Jouer",.it:"Inizia partita"],
        "settings":[.ptBR:"Configurações",.en:"Settings",.es:"Configuración",.ja:"設定",.zhHans:"设置",.zhHant:"設定",.ko:"설정",.de:"Einstellungen",.fr:"Réglages",.it:"Impostazioni"],
        "criterion":[.ptBR:"Critério",.en:"Criterion",.es:"Criterio",.ja:"回答方式",.zhHans:"答题规则",.zhHant:"作答規則",.ko:"답변 방식",.de:"Regel",.fr:"Règle",.it:"Regola"],
        "truncate":[.ptBR:"Truncar",.en:"Truncate",.es:"Truncar",.ja:"切り捨て",.zhHans:"截断",.zhHant:"截斷",.ko:"버림",.de:"Abschneiden",.fr:"Tronquer",.it:"Tronca"],
        "round":[.ptBR:"Arredondar",.en:"Round",.es:"Redondear",.ja:"四捨五入",.zhHans:"四舍五入",.zhHant:"四捨五入",.ko:"반올림",.de:"Runden",.fr:"Arrondir",.it:"Arrotonda"],
        "minimum":[.ptBR:"Mín. casas",.en:"Min. places",.es:"Mín. dec.",.ja:"最小桁数",.zhHans:"最少位数",.zhHant:"最少位數",.ko:"최소 자릿수",.de:"Mind. Stellen",.fr:"Déc. min.",.it:"Dec. min."],
        "free":[.ptBR:"Livre",.en:"Free",.es:"Libre",.ja:"自由",.zhHans:"不限",.zhHant:"不限",.ko:"자유",.de:"Frei",.fr:"Libre",.it:"Libero"],
        "difficulty":[.ptBR:"Dificuldade",.en:"Difficulty",.es:"Dificultad",.ja:"難易度",.zhHans:"难度",.zhHant:"難度",.ko:"난이도",.de:"Schwierigkeit",.fr:"Difficulté",.it:"Difficoltà"],
        "beginner":[.ptBR:"Iniciante",.en:"Beginner",.es:"Principiante",.ja:"初級",.zhHans:"初级",.zhHant:"初級",.ko:"초급",.de:"Anfänger",.fr:"Débutant",.it:"Principiante"],
        "intermediate":[.ptBR:"Intermediário",.en:"Intermediate",.es:"Intermedio",.ja:"中級",.zhHans:"中级",.zhHant:"中級",.ko:"중급",.de:"Fortgeschritten",.fr:"Intermédiaire",.it:"Intermedio"],
        "advanced":[.ptBR:"Avançado",.en:"Advanced",.es:"Avanzado",.ja:"上級",.zhHans:"高级",.zhHant:"進階",.ko:"고급",.de:"Experte",.fr:"Expert",.it:"Avanzato"],
        "language":[.ptBR:"Idioma",.en:"Language",.es:"Idioma",.ja:"言語",.zhHans:"语言",.zhHant:"語言",.ko:"언어",.de:"Sprache",.fr:"Langue",.it:"Lingua"],
        "phase":[.ptBR:"Fase",.en:"Phase",.es:"Fase",.ja:"ステージ",.zhHans:"阶段",.zhHant:"階段",.ko:"단계",.de:"Phase",.fr:"Phase",.it:"Fase"],
        "correct":[.ptBR:"Acertos",.en:"Correct",.es:"Aciertos",.ja:"正解",.zhHans:"答对",.zhHant:"答對",.ko:"정답",.de:"Richtig",.fr:"Bonnes rép.",.it:"Corrette"],
        "errors":[.ptBR:"Erros",.en:"Errors",.es:"Errores",.ja:"不正解",.zhHans:"错误",.zhHant:"錯誤",.ko:"오답",.de:"Fehler",.fr:"Erreurs",.it:"Errori"],
        "submit":[.ptBR:"Enviar",.en:"Submit",.es:"Enviar",.ja:"送信",.zhHans:"提交",.zhHant:"送出",.ko:"제출",.de:"Abgeben",.fr:"Valider",.it:"Invia"],
        "continue":[.ptBR:"Continuar",.en:"Continue",.es:"Continuar",.ja:"続ける",.zhHans:"继续",.zhHant:"繼續",.ko:"계속",.de:"Weiter",.fr:"Continuer",.it:"Continua"],
        "incorrect":[.ptBR:"Incorreto",.en:"Incorrect",.es:"Incorrecto",.ja:"不正解",.zhHans:"回答错误",.zhHant:"答案錯誤",.ko:"오답",.de:"Falsch",.fr:"Incorrect",.it:"Errato"],
        "timeout":[.ptBR:"Tempo esgotado",.en:"Time's up",.es:"Tiempo agotado",.ja:"時間切れ",.zhHans:"时间到",.zhHant:"時間到",.ko:"시간 초과",.de:"Zeit abgelaufen",.fr:"Temps écoulé",.it:"Tempo scaduto"],
        "correctAnswer":[.ptBR:"Correto",.en:"Correct",.es:"Correcto",.ja:"正解",.zhHans:"答对",.zhHant:"答對",.ko:"정답",.de:"Richtig",.fr:"Bonnes rép.",.it:"Corrette"],
        "victory":[.ptBR:"Vitória!",.en:"Victory!",.es:"¡Victoria!",.ja:"クリア！",.zhHans:"胜利！",.zhHant:"獲勝！",.ko:"승리!",.de:"Sieg!",.fr:"Victoire !",.it:"Vittoria!"],
        "gameOver":[.ptBR:"Game Over",.en:"Game Over",.es:"Game Over",.ja:"ゲーム終了",.zhHans:"游戏结束",.zhHant:"遊戲結束",.ko:"게임 종료",.de:"Spiel vorbei",.fr:"Partie terminée",.it:"Partita terminata"],
        "again":[.ptBR:"Jogar novamente",.en:"Play again",.es:"Jugar de nuevo",.ja:"もう一度プレイ",.zhHans:"再玩一次",.zhHant:"再玩一次",.ko:"다시 하기",.de:"Erneut spielen",.fr:"Rejouer",.it:"Gioca ancora"],
        "menu":[.ptBR:"Menu",.en:"Menu",.es:"Menú",.ja:"メニュー",.zhHans:"菜单",.zhHant:"選單",.ko:"메뉴",.de:"Menü",.fr:"Menu",.it:"Menu"],
        "resume":[.ptBR:"Continuar jogo",.en:"Resume game",.es:"Continuar juego",.ja:"ゲーム再開",.zhHans:"继续游戏",.zhHant:"繼續遊戲",.ko:"게임 재개",.de:"Spiel fortsetzen",.fr:"Reprendre la partie",.it:"Riprendi partita"],
        "paused":[.ptBR:"Jogo pausado",.en:"Game paused",.es:"Juego pausado",.ja:"一時停止中",.zhHans:"游戏已暂停",.zhHant:"遊戲已暫停",.ko:"게임 일시 정지",.de:"Spiel pausiert",.fr:"Partie en pause",.it:"Partita in pausa"],
        "decimalSeparator":[.ptBR:"Separador decimal",.en:"Decimal separator",.es:"Separador decimal",.ja:"小数点",.zhHans:"小数点",.zhHant:"小數點",.ko:"소수점",.de:"Dezimaltrennzeichen",.fr:"Séparateur décimal",.it:"Separatore decimale"],
        "delete":[.ptBR:"Apagar",.en:"Delete",.es:"Borrar",.ja:"削除",.zhHans:"删除",.zhHant:"刪除",.ko:"지우기",.de:"Löschen",.fr:"Effacer",.it:"Cancella"],
        "yourAnswer":[.ptBR:"Sua resposta",.en:"Your answer",.es:"Tu respuesta",.ja:"あなたの回答",.zhHans:"你的答案",.zhHant:"你的答案",.ko:"내 답변",.de:"Deine Antwort",.fr:"Votre réponse",.it:"La tua risposta"],
        "endGameQuestion":[.ptBR:"Encerrar o jogo?",.en:"End game?",.es:"¿Terminar el juego?",.ja:"ゲームを終了しますか？",.zhHans:"结束游戏？",.zhHant:"結束遊戲？",.ko:"게임을 종료할까요?",.de:"Spiel beenden?",.fr:"Terminer la partie ?",.it:"Terminare la partita?"],
        "endGame":[.ptBR:"Encerrar jogo",.en:"End game",.es:"Terminar juego",.ja:"ゲーム終了",.zhHans:"结束游戏",.zhHant:"結束遊戲",.ko:"게임 종료",.de:"Spiel beenden",.fr:"Terminer",.it:"Termina partita"],
        "returnToGame":[.ptBR:"Voltar ao jogo",.en:"Back to game",.es:"Volver al juego",.ja:"ゲームに戻る",.zhHans:"返回游戏",.zhHant:"返回遊戲",.ko:"게임으로 돌아가기",.de:"Zurück zum Spiel",.fr:"Retour au jeu",.it:"Torna alla partita"],
        "automatic":[.ptBR:"Automático",.en:"Automatic",.es:"Automático",.ja:"自動",.zhHans:"自动",.zhHant:"自動",.ko:"자동",.de:"Automatisch",.fr:"Automatique",.it:"Automatico"]
    ]
    static func value(_ key:String, language:WatchLanguage)->String { table[key]?[language.resolved] ?? key }
}
