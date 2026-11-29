-- WXEX2-10 カーニバル　－ＱＢ－
-- 【自】：このルリグがアタックしたとき、対戦相手の場とエナゾーンからカード名に《サーバント》を含むすべてのカードをトラッシュに置く。
-- 【起】《ターン１回》《赤×0》：シグニのカード名１つを宣言する。このターン、対戦相手のすべての領域にある宣言されたカード名のカードは《サーバント　ＺＥＲＯ》になる。
-- 【起】《ターン１回》ジョーカー《アタックフェイズアイコン》《コインアイコン》：対戦相手のシグニゾーンからシグニ１体を対象とし、それを手札に戻す。対戦相手の手札を見て、そのシグニ以下のレベルを持つシグニ１枚を選び、対戦相手はそれを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return aux.NameHas(x,"サーバント") end,tp,0,LOCATION_SZONE+LOCATION_ENA,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    local cid=Duel.AnnounceCard(tp)
    -- [の間] このターン 「《サーバント　ＺＥＲＯ》になる」: 능력 상실·기본 파워 1000·레벨 1로 근사(WXK03 カーニバル －MAIS－와 같다)
    local all=LOCATION_SZONE+LOCATION_HAND+LOCATION_MDECK+LOCATION_TRASH+LOCATION_ENA+LOCATION_LIFE+LOCATION_CHECK
    local function zero(code,v)
      local z=Effect.CreateEffect(e:GetHandler())
      z:SetType(EFFECT_TYPE_FIELD)
      z:SetCode(code)
      z:SetTargetRange(0,all)
      z:SetTarget(function(ef,x) return x:IsCardName(cid) end)
      if v then z:SetValue(v) end
      z:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(z,tp)
    end
    zero(EFFECT_LOSE_ABILITY)
    zero(EFFECT_SET_BASE_POWER,1000)
    zero(EFFECT_CHANGE_LEVEL,1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCountLimit(1)
  e3:SetCoinCost(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local lv=tc:GetLevel()
    Duel.SendToHand(tc,REASON_EFFECT)
    -- 「効果を受けない」로 남아도 그 레벨로(FAQ 5). 고를 수 있으면 반드시 고른다(FAQ 2), 내는 존은 상대가(FAQ 4)
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    Duel.ConfirmCards(tp,hand)
    local g=hand:Filter(function(x) return x:IsSigni() and x:GetLevel()<=lv end,nil)
    local x=Duel.SelectCards(tp,g,math.min(1,g:GetCount()),1):GetFirst()
    if x then Duel.PutOnField(x,1-tp) end
  end)
  c:RegisterEffect(e3)
end
