-- SPDi43-30 羅星姫 Ｔヒュドラム
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《アンストッパブル　Dr.タマゴ》がいる場合、以下の２つから１つを選ぶ。①アップ状態のこのシグニをダウンしてもよい。そうした場合、対戦相手は手札を２枚捨てる。②対戦相手の手札が０枚の場合、手札から青のカードを２枚捨ててもよい。そうした場合、ターン終了時まで、このシグニは【アサシン】を得る。
-- 【出】：あなたのデッキの一番上を見る。そのカードをデッキの一番下に置いてもよい。
local s,id=GetID()
local TAMAGO=948
local function blue(x) return x:IsColor(COLOR_BLUE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(TAMAGO) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      if h:IsLocation(LOCATION_SIGNI) and h:IsUp() and Duel.SelectYesNo(tp) then
        Duel.Down(h)
        aux.Discard(1-tp,2)
      end
      return
    end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>0 then return end
    if Duel.GetMatchingGroup(blue,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,blue),REASON_EFFECT+REASON_DISCARD)==2 and h:IsLocation(LOCATION_SIGNI) then
      aux.GrantKeyword(e,h,EFFECT_ASSASSIN)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()==0 then return end
    Duel.ConfirmCards(tp,top)
    if Duel.SelectYesNo(tp) then Duel.SendToDeckBottom(top,false) end
  end)
  c:RegisterEffect(e2)
end
