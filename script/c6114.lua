-- WXEX2-01 祝輪の巫女　タマヨリヒメ
-- 【自】《ターン１回》：アタックフェイズの間、あなたのシグニ１体がダウン状態になったとき、＜アーム＞か＜ウェポン＞のシグニ１体を対象とし、それとこのルリグをアップする。
-- 【自】：このルリグがアタックしたとき、あなたのアップ状態のシグニ１体をダウンしてもよい。そうした場合、このターン、対戦相手はこの方法でダウンしたシグニと同じレベルのシグニで【ガード】ができない。
-- 【起】《アタックフェイズアイコン》エクシード２：あなたのデッキから＜アーム＞か＜ウェポン＞のシグニ１枚を探して場に出し、デッキをシャッフルする。
local s,id=GetID()
s.aw=function(x) return x:IsSigni() and (x:IsClass(0,RACE_ARM) or x:IsClass(0,RACE_WEAPON)) end
function s.initial_effect(c)
  -- 【自】《ターン１回》 효과로 다운(EVENT_DOWN)도, 어택해서 다운한 것도(FAQ 3). 턴 1회는 둘이 함께 센다
  local used={}
  local function con(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetPhase()==PHASE_ATTACK and used[tp]~=Duel.GetTurnCount() and x and x:IsSigni() and x:GetControler()==tp
  end
  for _,code in ipairs{EVENT_DOWN,EVENT_ATTACK} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    e1:SetRange(LOCATION_LRIG)
    e1:SetCondition(con)
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      used[tp]=Duel.GetTurnCount()
      Duel.SelectTarget(tp,s.aw,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.Up(tc) end
      Duel.Up(e:GetHandler())
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsUp() end,tp,LOCATION_SZONE,0,nil),0,1):GetFirst()
    if not x then return end
    local lv=x:GetLevel()
    Duel.Down(x)
    -- [まで] このターン. 여러 번 어택하면 레벨마다 따로(FAQ 4)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_GUARD)
    e1:SetTarget(function(e,x) return x:IsSigni() and x:GetLevel()==lv end)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(2)
  e3:SetOperation(function(e,tp)
    local x=aux.Search(tp,s.aw,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e3)
end
