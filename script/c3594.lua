-- WX24-P4-012 進日の使途　小湊るう子
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜るう子＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたのデッキの上からカードを１０枚見る。その中からカードを２枚まで手札に加え、残りをデッキに加えてシャッフルする。
-- 【起】《ゲーム１回》夢限の理《白×0》：《リコレクトアイコン》［４枚以上］対戦相手のシグニ１体を対象とし、それをトラッシュに置く。このターンの、次のあなたのアタックフェイズ開始時、あなたのすべてのシグニをアップする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜るう子＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_RUUKO) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,10)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,0,2)
    if a:GetCount()>0 then Duel.SendToHand(a) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  -- 상대 시그니가 없어도 쓸 수 있다(FAQ 2). 바로 다음 어택 페이즈만(FAQ 3)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,1,nil):GetFirst()
    if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
    -- [の間] 「このターンの、次のあなたのアタックフェイズ開始時」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,2))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2) return Duel.GetTurnPlayer()==tp2 end)
    e1:SetOperation(function(e2,tp2)
      for x in Duel.GetMatchingGroup(Card.IsSigni,tp2,LOCATION_SIGNI,0,nil):Iter() do Duel.Up(x) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
