-- WX25-P1-061 コードアンティーク　パルテノ
-- 【自】《ターン１回》：あなたのシグニ１体がトラッシュから場に出たとき、あなたの場に《冒険の鍵主　ウムル＝トレ》がいる場合、ターン終了時まで、このシグニは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。」を得る。
-- 【出】：あなたのデッキの上からカードを３枚トラッシュに置く。その後、この方法でトラッシュに置かれたカードの中から＜古代兵器＞のシグニ１枚を対象とし、《黒》を支払ってもよい。そうした場合、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신이 트래시에서 나왔을 때도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return eg:Filter(function(x) return x:GetControler()==tp and x:IsPreviousLocation(LOCATION_TRASH) end,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(3889) end,tp,LOCATION_LRIG,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] ターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then aux.AddPower(e2,tc,-8000) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    Duel.SendToTrash(g,REASON_EFFECT)
    local cand=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() and x:IsClass(0,RACE_KODAIHEIKI) end,nil)
    local x=Duel.SelectTarget(tp,function(y) return cand:IsContains(y) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if x and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
end
