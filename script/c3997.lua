-- WX25-P2-030 ミュウ＝パピヨン
-- 【自】《自分ターン》《ターン２回》：あなたの＜凶蟲＞のシグニ１体が場に出たとき、以下の２つから１つを選ぶ。①対戦相手のデッキの上からカードを２枚トラッシュに置く。②対戦相手のシグニ１体を対象とし、対戦相手のトラッシュからカード１枚をそれの【チャーム】にする。
-- 【起】《ゲーム１回》サイレント《黒×0》：次の対戦相手のターン終了時まで、このルリグは「【自】：対戦相手のシグニ１体が場に出たとき、ターン終了時まで、そのシグニは能力を失う。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and eg:Filter(function(x) return x:GetControler()==tp and x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,nil):GetCount()>0
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,2),REASON_EFFECT) return end
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or tc:GetCharm() then return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,0,LOCATION_TRASH,nil),1,1):GetFirst()
    if x then Duel.Charm(x,tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで このルリグが得る【自】. 나온 시그니의 【出】은 그대로 발동한다(FAQ 1)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ON_PLAY)
    g:SetRange(LOCATION_LRIG)
    g:SetCondition(function(e2,tp2,eg) return eg:Filter(function(x) return x:GetControler()~=tp2 and x:IsSigni() end,nil):GetCount()>0 end)
    g:SetOperation(function(e2,tp2,eg)
      for x in eg:Filter(function(y) return y:GetControler()~=tp2 and y:IsSigni() and y:IsLocation(LOCATION_SIGNI) end,nil):Iter() do
        -- [まで] ターン終了時まで
        local e3=Effect.CreateEffect(e2:GetHandler())
        e3:SetType(EFFECT_TYPE_SINGLE)
        e3:SetCode(EFFECT_LOSE_ABILITY)
        e3:SetReset(RESET_PHASE+PHASE_END)
        x:RegisterEffect(e3)
      end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
